import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { image } from '@kit.ImageKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';
import dataPreferences from '@ohos.data.preferences';
import { EditableTitleBar, EditableLeftIconType } from '@kit.ArkUI';


interface TranslateBounds {
  maxTx: number;
  minTx: number;
  maxTy: number;
  minTy: number;
}

interface ClampResult {
  x: number;
  y: number;
}


@Component
export struct BannerDetail {
  bannerParam: Record<string, Object> = {};
  navPathStack: NavPathStack = new NavPathStack();
  private TAG: string = "BannerDetail";

  @State private showCropSheet: boolean = false;
  @State private showEditSheet: boolean = false;
  @State private editSheetType: 'name' | 'breed' = 'name';


  @State mUserPixel: image.PixelMap | undefined = undefined;
  @State mTargetPixel: image.PixelMap | undefined = undefined;

  // 绑定 AppStorage，通过响应式系统写入
  @StorageLink('petInfo') petInfoStorage: string = '';

  // 宠物信息表单
  @State private petName: string = '';
  @State private petBreed: string = '';
  @State private petGender: string = ''; // 'unknown' | 'male' | 'female'

  @State private petNeutered: string = ''; // 'unknown' | 'neutered' | 'not_neutered'
  @State private petBirthday: string = ''; // 格式：YYYY-MM-DD
  @State private petArrivalDate: string = '';


  // 手势状态
  @State private imageScale: number = 1;
  @State private imageTranslateX: number = 0;
  @State private imageTranslateY: number = 0;
  private minScale: number = 1;
  private maxScale: number = 3;
  private panStartTranslateX: number = 0;
  private panStartTranslateY: number = 0;
  private pinchStartScale: number = 1;
  private imgPixelW: number = 0;
  private imgPixelH: number = 0;
  private stackWidth: number = 0;
  private stackHeight: number = 0;
  // Cover 等效显式尺寸（替代 ImageFit.Cover + scale 导致的冲突）
  @State private coverW: number = 0;
  @State private coverH: number = 0;
  @State private coverOffsetX: number = 0;
  @State private coverOffsetY: number = 0;
  private mRenderingContextSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private mCanvasRenderingContext2D: CanvasRenderingContext2D =
    new CanvasRenderingContext2D(this.mRenderingContextSettings);

  @State private genderIndex: number = -1;
  @State private genderValue: string = '请选择';
  private readonly genderOptions: SelectOption[] = [
    { value: '未知' },
    { value: '雄性' },
    { value: '雌性' }
  ];

  @State private neuteredIndex: number = -1;
  @State private neuteredValue: string = '请选择';

  private scroller: Scroller = new Scroller();
  private readonly neuteredOptions: SelectOption[] = [
    { value: '未知' },
    { value: '已绝育' },
    { value: '未绝育' }
  ];

  private get genderLabel(): string {
    if (this.petGender === 'male') return '雄性';
    if (this.petGender === 'female') return '雌性';
    if (this.petGender === 'unknown') return '未知';
    return '请选择';
  }

  // 编辑弹窗输入验证
  private getEditInputValue(): string {
    return this.editSheetType === 'name' ? this.petName : this.petBreed;
  }

  private isEditInputValid(): boolean {
    return this.getEditInputValue().length >= 2;
  }

  private hasEditInputError(): boolean {
    const v = this.getEditInputValue();
    return v.length > 0 && v.length < 2;
  }

  aboutToAppear(): void {
    const editMode = this.bannerParam?.['editMode'] as boolean ?? false;
    const editIndex = this.bannerParam?.['editIndex'] as number ?? -1;
    if (editMode) {
      if (editIndex >= 0) {
        this.loadFromPetList(editIndex);
      } else {
        this.loadExistingData();
      }
    }
  }

  private loadExistingData(): void {
    try {
      const saved: Record<string, string> = JSON.parse(this.petInfoStorage);
      this.petName = saved['name'] || '';
      this.petBreed = saved['breed'] || '';
      this.petGender = saved['gender'] || '';
      this.petBirthday = saved['birthday'] || '';
      this.petArrivalDate = saved['arrivalDate'] || '';
      this.petNeutered = saved['neutered'] || '';

      // 同步 Select 索引
      this.syncGenderSelect();
      this.syncNeuteredSelect();

      // 加载已保存的头像
      const imagePath = saved['imagePath'] || '';
      if (imagePath) {
        this.loadSavedImage(imagePath);
      }
    } catch (e) {
      console.error(this.TAG, '加载已有数据失败: ' + JSON.stringify(e));
    }
  }

  private syncGenderSelect(): void {
    const map: Record<string, [number, string]> = {
      'unknown': [0, '未知'],
      'male': [1, '雄性'],
      'female': [2, '雌性']
    };
    const entry = map[this.petGender];
    if (entry) {
      this.genderIndex = entry[0];
      this.genderValue = entry[1];
    }
  }

  private syncNeuteredSelect(): void {
    const map: Record<string, [number, string]> = {
      'unknown': [0, '未知'],
      'neutered': [1, '已绝育'],
      'not_neutered': [2, '未绝育']
    };
    const entry = map[this.petNeutered];
    if (entry) {
      this.neuteredIndex = entry[0];
      this.neuteredValue = entry[1];
    }
  }

  private async loadSavedImage(imagePath: string): Promise<void> {
    try {
      const file = fs.openSync(imagePath, fs.OpenMode.READ_ONLY);
      const size = fs.statSync(file.fd).size;
      const buffer = new ArrayBuffer(size);
      fs.readSync(file.fd, buffer);
      fs.closeSync(file);

      const imageSource = image.createImageSource(buffer);
      this.mTargetPixel = await imageSource.createPixelMap({});
    } catch (e) {
      console.error(this.TAG, '重新加载头像失败: ' + JSON.stringify(e));
    }
  }

  /**
   * 从相册选择图片
   */
  private async getPictureFromAlbum() {
    let PhotoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
    PhotoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
    PhotoSelectOptions.maxSelectNumber = 1;

    let photoPicker = new photoAccessHelper.PhotoViewPicker();
    let photoSelectResult: photoAccessHelper.PhotoSelectResult = await photoPicker.select(PhotoSelectOptions);
    let albumPath = photoSelectResult.photoUris[0];
    console.info(this.TAG, 'getPictureFromAlbum albumPath= ' + albumPath);
    await this.getImageByPath(albumPath);
  }

  /**
   * 获取图片 PixelMap，解码后弹出半模态裁剪面板
   */
  private async getImageByPath(path: string) {
    console.info(this.TAG, 'getImageByPath path: ' + path);
    try {
      const file = fs.openSync(path, fs.OpenMode.READ_ONLY);
      let photoSize = fs.statSync(file.fd).size;
      console.info(this.TAG, 'Photo Size: ' + photoSize);
      let buffer = new ArrayBuffer(photoSize);
      fs.readSync(file.fd, buffer);
      fs.closeSync(file);
      const imageSource = image.createImageSource(buffer);

      // createPixelMap({}) 在 HarmonyOS 中会自动应用 EXIF 方向，
      // 无需手动读取 Orientation 并调用 rotate()，否则会导致双重旋转
      this.mUserPixel = await imageSource.createPixelMap({});

      let imgInfo = await this.mUserPixel.getImageInfo();
      this.imgPixelW = imgInfo.size.width;
      this.imgPixelH = imgInfo.size.height;
      console.info(this.TAG, `PixelMap: ${this.imgPixelW}x${this.imgPixelH}`);
      this.imageScale = 1;
      this.imageTranslateX = 0;
      this.imageTranslateY = 0;
      this.showCropSheet = true;
    } catch (e) {
      console.info(this.TAG, 'getImage e: ' + JSON.stringify(e));
    }
  }

  /**
   * 显示坐标 → 像素坐标映射
   */
  private displayToPixelRegion(
    displayX: number, displayY: number,
    displayW: number, displayH: number,
    imageDisplayW: number, imageDisplayH: number,
    imagePixelW: number, imagePixelH: number,
    imageOffsetX: number = 0, imageOffsetY: number = 0
  ): image.Region {
    const scaleX = imagePixelW / imageDisplayW;
    const scaleY = imagePixelH / imageDisplayH;
    return {
      x: Math.round((displayX - imageOffsetX) * scaleX),
      y: Math.round((displayY - imageOffsetY) * scaleY),
      size: {
        width: Math.round(displayW * scaleX),
        height: Math.round(displayH * scaleY)
      }
    };
  }

  /**
   * 计算 Cover 等效的显式尺寸（不用 ImageFit.Cover + scale，改用 Fill + 显式宽高/位置）
   */
  private computeCoverLayout(cw: number, ch: number): void {
    if (cw <= 0 || ch <= 0 || this.imgPixelW <= 0 || this.imgPixelH <= 0) {
      return;
    }
    // 裁剪框尺寸与 Banner 卡片一致：宽度 = 容器宽 - 32(对应卡片左右 16px padding)，比例 16:9
    const cropW = cw - 32;
    const cropH = cropW * 9 / 16;
    const scale = Math.max(cropW / this.imgPixelW, cropH / this.imgPixelH);
    this.coverW = this.imgPixelW * scale;
    this.coverH = this.imgPixelH * scale;
    this.coverOffsetX = (cw - this.coverW) / 2;
    this.coverOffsetY = (ch - this.coverH) / 2;
    this.minScale = 1.0;
    // 重置缩放/偏移
    this.imageScale = 1;
    this.imageTranslateX = 0;
    this.imageTranslateY = 0;
  }

  /**
   * 确认裁剪：取景框 → 像素坐标
   */
  private async confirmCrop() {
    if (!this.mUserPixel) {
      return;
    }
    try {
      let cp = await this.copyPixelMap(this.mUserPixel);
      let cw = this.stackWidth || this.mCanvasRenderingContext2D.width;
      let ch = this.stackHeight || this.mCanvasRenderingContext2D.height;
      // 裁剪框坐标（与 Banner 卡片尺寸一致）
      const cropW = cw - 32;
      const cropH = cropW * 9 / 16;
      const cropX = (cw - cropW) / 2;
      const cropY = (ch - cropH) / 2;
      const cW = this.coverW;
      const cH = this.coverH;
      const bx = this.coverOffsetX;
      const by = this.coverOffsetY;
      const tx = this.imageTranslateX;
      const ty = this.imageTranslateY;
      const s = this.imageScale;
      const imgW = this.imgPixelW;
      const imgH = this.imgPixelH;
      // 图片视觉中心
      const cx = bx + cW / 2 + tx;
      const cy = by + cH / 2 + ty;
      // 裁剪框四角 → 像素坐标
      const toPixel = (dx: number, dy: number): ClampResult => ({
        x: imgW / 2 + (dx - cx) * imgW / (cW * s),
        y: imgH / 2 + (dy - cy) * imgH / (cH * s)
      });
      const tl = toPixel(cropX, cropY);
      const br = toPixel(cropX + cropW, cropY + cropH);
      const region: image.Region = {
        x: Math.max(0, Math.round(Math.min(tl.x, br.x))),
        y: Math.max(0, Math.round(Math.min(tl.y, br.y))),
        size: {
          width: Math.min(imgW, Math.round(Math.abs(br.x - tl.x))),
          height: Math.min(imgH, Math.round(Math.abs(br.y - tl.y)))
        }
      };
      console.info(this.TAG, `crop region: x=${region.x} y=${region.y} w=${region.size.width} h=${region.size.height}`);
      cp.cropSync(region);
      this.mTargetPixel = cp;
      this.showCropSheet = false;
    } catch (e) {
      console.error(this.TAG, 'confirmCrop error: ' + JSON.stringify(e));
    }
  }

  private cancelCrop() {
    this.showCropSheet = false;
    this.mUserPixel = undefined;
    this.imageScale = 1;
    this.imageTranslateX = 0;
    this.imageTranslateY = 0;
  }

  async copyPixelMap(pixel: PixelMap): Promise<PixelMap> {
    const info: image.ImageInfo = await pixel.getImageInfo();
    const buffer: ArrayBuffer = new ArrayBuffer(pixel.getPixelBytesNumber());
    await pixel.readPixelsToBuffer(buffer);
    const opts: image.InitializationOptions = {
      editable: true,
      // srcPixelFormat：告诉 createPixelMap buffer 中数据的实际格式，避免 RGBA/BGRA 通道错位导致颜色异常
      srcPixelFormat: info.pixelFormat,
      pixelFormat: image.PixelMapFormat.RGBA_8888,
      size: { height: info.size.height, width: info.size.width }
    };
    return image.createPixelMap(buffer, opts);
  }

  // ==================== 日期选择 ====================

  private showDatePicker(type: string) {
    DatePickerDialog.show({
      start: new Date('2000-1-1'),
      end: new Date('2030-12-31'),
      selected: new Date(),
      lunar: false,
      onAccept: (value: DatePickerResult) => {
        let dateStr = `${value.year}-${String(value.month! + 1).padStart(2, '0')}-${String(value.day!).padStart(2, '0')}`;
        if (type === 'birthday') {
          this.petBirthday = dateStr;
        } else if (type === 'arrival') {
          this.petArrivalDate = dateStr;
        }
      }
    });
  }

  // ==================== 校验与保存 ====================

  /**
   * 校验所有必填项，返回错误信息列表
   */
  private validationErrors(): string[] {
    const errors: string[] = [];
    if (!this.mTargetPixel) {
      errors.push('请添加宠物头像');
    }
    if (!this.petName || this.petName.length < 2) {
      errors.push('请填写宠物名称（至少2个字符）');
    }
    if (!this.petBreed || this.petBreed.length < 2) {
      errors.push('请填写宠物品种（至少2个字符）');
    }
    if (!this.petGender) {
      errors.push('请选择宠物性别');
    }
    if (!this.petNeutered) {
      errors.push('请选择是否绝育');
    }
    if (!this.petBirthday) {
      errors.push('请选择出生日期');
    }
    if (!this.petArrivalDate) {
      errors.push('请选择到家日期');
    }
    return errors;
  }

  /**
   * 保存宠物头像到沙箱目录
   */
  private async saveAvatarToFile(imagePath: string): Promise<void> {
    // 使用 ImagePacker 将 PixelMap 编码为 JPEG
    const packer = image.createImagePacker();
    const packOpts: image.PackingOption = { format: 'image/jpeg', quality: 95 };
    const arrayBuffer: ArrayBuffer = await packer.packing(this.mTargetPixel!, packOpts);

    // 写入沙箱文件
    const file = fs.openSync(imagePath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
    fs.writeSync(file.fd, arrayBuffer);
    fs.closeSync(file);
  }

  /**
   * 保存宠物信息：校验 → 存头像 → 写入 AppStorage → 持久化 → 返回首页
   */
  private async savePetInfo() {
    // 1. 校验必填项
    const errors = this.validationErrors();
    if (errors.length > 0) {
      AlertDialog.show({
        title: '信息不完整',
        message: '请完善以下信息：\n' + errors.join('\n'),
        confirm: { value: '知道了', fontColor: '#007AFF', action: () => {} }
      });
      return;
    }

    try {
      // 2. 获取沙箱目录，保存裁剪后的头像（每个宠物用唯一文件名，避免互相覆盖）
      const context = getContext(this);
      const timestamp = Date.now();
      const safeName = this.petName.replace(/[^a-zA-Z0-9\u4e00-\u9fa5]/g, '_');
      const imagePath = context.filesDir + `/pet_${safeName}_${timestamp}.jpg`;
      await this.saveAvatarToFile(imagePath);

      // 3. 保存宠物信息到 AppStorage
      const petInfoJson = JSON.stringify({
        name: this.petName,
        breed: this.petBreed,
        gender: this.petGender,
        neutered: this.petNeutered,
        birthday: this.petBirthday,
        arrivalDate: this.petArrivalDate,
        imagePath: imagePath
      });
      this.petInfoStorage = petInfoJson;

      // 4. 追加到 petList（支持多只宠物卡片），同时持久化到 preferences
      await this.appendToPetList(petInfoJson);
      await this.saveToPreferences(petInfoJson);

      console.info(this.TAG, `宠物信息保存成功: ${petInfoJson}`);

      // 5. 提示成功并返回首页
      AlertDialog.show({
        title: '保存成功',
        message: '宠物信息已保存，首页将自动更新',
        confirm: {
          value: '确定',
          fontColor: '#007AFF',
          action: () => {
            this.navPathStack.pop();
          }
        }
      });
    } catch (e) {
      console.error(this.TAG, '保存宠物信息失败: ' + JSON.stringify(e));
      AlertDialog.show({
        title: '保存失败',
        message: '请稍后重试',
        confirm: { value: '知道了', fontColor: '#007AFF', action: () => {} }
      });
    }
  }

  /**
   * 持久化宠物信息到 preferences（应用重启后数据保留）
   */
  private async saveToPreferences(petInfoJson: string): Promise<void> {
    try {
      const context = getContext(this);
      const preferences = await dataPreferences.getPreferences(context, 'petInfoStore');
      await preferences.put('petInfo', petInfoJson);
      await preferences.flush();
    } catch (e) {
      console.error(this.TAG, '持久化保存失败: ' + JSON.stringify(e));
    }
  }

  /**
   * 从 petList 指定索引加载已有数据
   */
  private loadFromPetList(index: number): void {
    try {
      const listStr = AppStorage.get<string>('petList') || '[]';
      const list: Record<string, string>[] = JSON.parse(listStr);
      const saved = list[index];
      if (!saved) {
        return;
      }
      this.petName = saved['name'] || '';
      this.petBreed = saved['breed'] || '';
      this.petGender = saved['gender'] || '';
      this.petBirthday = saved['birthday'] || '';
      this.petArrivalDate = saved['arrivalDate'] || '';
      this.petNeutered = saved['neutered'] || '';
      this.syncGenderSelect();
      this.syncNeuteredSelect();
      const imagePath = saved['imagePath'] || '';
      if (imagePath) {
        this.loadSavedImage(imagePath);
      }
    } catch (e) {
      console.error(this.TAG, '从 petList 加载失败: ' + JSON.stringify(e));
    }
  }

  /**
   * 将新宠物追加到 petList（多宠列表），并持久化到 preferences
   */
  private async appendToPetList(petInfoJson: string): Promise<void> {
    try {
      // 读取现有列表
      let existingList: string = AppStorage.get<string>('petList') || '[]';
      let list: Record<string, string>[] = JSON.parse(existingList);
      let newPet: Record<string, string> = JSON.parse(petInfoJson);
      // 优先按 editIndex 替换，否则回退到按 name 匹配或追加
      const editIndex = this.bannerParam?.['editIndex'] as number ?? -1;
      if (editIndex >= 0) {
        list[editIndex] = newPet;
      } else {
        const editMode = this.bannerParam?.['editMode'] as boolean ?? false;
        if (editMode) {
          const idx = list.findIndex((p: Record<string, string>) => p['name'] === newPet['name']);
          if (idx >= 0) {
            list[idx] = newPet;
          } else {
            list.push(newPet);
          }
        } else {
          list.push(newPet);
        }
      }
      const newListJson: string = JSON.stringify(list);
      AppStorage.set('petList', newListJson);
      // 持久化
      const context = getContext(this);
      const preferences = await dataPreferences.getPreferences(context, 'petInfoStore');
      await preferences.put('petList', newListJson);
      await preferences.flush();
    } catch (e) {
      console.error(this.TAG, '追加 petList 失败: ' + JSON.stringify(e));
    }
  }

  /**
   * 删除当前编辑的宠物：确认弹窗 → 从 petList 移除 → 更新持久化 → 返回首页
   */
  private async deletePetInfo(): Promise<void> {
    AlertDialog.show({
      title: '删除当前宠物',
      message: '确定要删除"' + this.petName + '"的信息吗？此操作不可恢复。',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      buttons: [
        {
          value: '取消',
          fontColor: '#007AFF',
          action: () => {}
        },
        {
          value: '删除',
          fontColor: '#FF3B30',
          action: async () => {
            try {
              const context = getContext(this);
              const preferences = await dataPreferences.getPreferences(context, 'petInfoStore');

              // 1. 从 petList 中移除当前宠物
              const editIndex = this.bannerParam?.['editIndex'] as number ?? -1;
              let existingList: string = AppStorage.get<string>('petList') || '[]';
              let list: Record<string, string>[] = JSON.parse(existingList);

              if (editIndex >= 0) {
                // 按索引删除
                list.splice(editIndex, 1);
              } else {
                // 按名称匹配删除
                const idx = list.findIndex((p: Record<string, string>) => p['name'] === this.petName);
                if (idx >= 0) {
                  list.splice(idx, 1);
                }
              }

              const newListJson: string = JSON.stringify(list);
              AppStorage.set('petList', newListJson);
              await preferences.put('petList', newListJson);

              // 2. 如果 petList 为空，同时清除旧 petInfo
              if (list.length === 0) {
                this.petInfoStorage = '';
                await preferences.delete('petInfo');
              }

              await preferences.flush();
              console.info(this.TAG, '宠物"' + this.petName + '"已删除');

              // 3. 返回首页
              this.navPathStack.pop();
            } catch (e) {
              console.error(this.TAG, '删除宠物信息失败: ' + JSON.stringify(e));
            }
          }
        }
      ]
    });
  }



  private onCanvasReady = () => {
    if (!this.mCanvasRenderingContext2D) {
      return;
    }
    let cr = this.mCanvasRenderingContext2D;
    let canvasW = cr.width;
    let canvasH = cr.height;

    let cropW = canvasW - 32;
    let cropH = cropW * 9 / 16;
    let cropX = (canvasW - cropW) / 2;
    let cropY = (canvasH - cropH) / 2;
    let radius = 12;

    cr.fillStyle = '#AA000000';
    cr.fillRect(0, 0, canvasW, canvasH);
    cr.globalCompositeOperation = 'destination-out';
    cr.fillStyle = 'white';
    cr.beginPath();
    cr.moveTo(cropX + radius, cropY);
    cr.lineTo(cropX + cropW - radius, cropY);
    cr.arcTo(cropX + cropW, cropY, cropX + cropW, cropY + radius, radius);
    cr.lineTo(cropX + cropW, cropY + cropH - radius);
    cr.arcTo(cropX + cropW, cropY + cropH, cropX + cropW - radius, cropY + cropH, radius);
    cr.lineTo(cropX + radius, cropY + cropH);
    cr.arcTo(cropX, cropY + cropH, cropX, cropY + cropH - radius, radius);
    cr.lineTo(cropX, cropY + radius);
    cr.arcTo(cropX, cropY, cropX + radius, cropY, radius);
    cr.closePath();
    cr.fill();
    cr.globalCompositeOperation = 'source-over';
    cr.strokeStyle = '#FFFFFF';
    cr.lineWidth = 2;
    cr.beginPath();
    cr.moveTo(cropX + radius, cropY);
    cr.lineTo(cropX + cropW - radius, cropY);
    cr.arcTo(cropX + cropW, cropY, cropX + cropW, cropY + radius, radius);
    cr.lineTo(cropX + cropW, cropY + cropH - radius);
    cr.arcTo(cropX + cropW, cropY + cropH, cropX + cropW - radius, cropY + cropH, radius);
    cr.lineTo(cropX + radius, cropY + cropH);
    cr.arcTo(cropX, cropY + cropH, cropX, cropY + cropH - radius, radius);
    cr.lineTo(cropX, cropY + radius);
    cr.arcTo(cropX, cropY, cropX + radius, cropY, radius);
    cr.closePath();
    cr.stroke();
  }

  // ==================== 边界约束（确保图片始终覆盖取景框） ====================

  private getCoverTranslateBounds(): TranslateBounds {
    const cw = this.stackWidth || this.mCanvasRenderingContext2D.width;
    const ch = this.stackHeight || this.mCanvasRenderingContext2D.height;
    if (cw <= 0 || ch <= 0 || this.coverW <= 0) {
      return { maxTx: 0, minTx: 0, maxTy: 0, minTy: 0 };
    }
    const cropW = cw - 32;
    const cropH = cropW * 9 / 16;
    const cropX = (cw - cropW) / 2;
    const cropY = (ch - cropH) / 2;
    const cW = this.coverW;
    const cH = this.coverH;
    const bx = this.coverOffsetX;
    const by = this.coverOffsetY;
    const s = this.imageScale;
    // 图片视觉位置 = (bx + tx - cW*(s-1)/2, by + ty - cH*(s-1)/2)
    // 必须覆盖裁剪框：左缘≤cropX, 右缘≥cropX+cropW
    const txMin = cropX + cropW - bx - cW * (s + 1) / 2;
    const txMax = cropX - bx + cW * (s - 1) / 2;
    const tyMin = cropY + cropH - by - cH * (s + 1) / 2;
    const tyMax = cropY - by + cH * (s - 1) / 2;
    return {
      maxTx: Math.max(txMin, txMax),
      minTx: Math.min(txMin, txMax),
      maxTy: Math.max(tyMin, tyMax),
      minTy: Math.min(tyMin, tyMax)
    };
  }

  private clampTranslateToBounds(tx: number, ty: number): ClampResult {
    let b = this.getCoverTranslateBounds();
    return { x: Math.max(b.minTx, Math.min(b.maxTx, tx)), y: Math.max(b.minTy, Math.min(b.maxTy, ty)) };
  }

  private snapToBounds() {
    let c = this.clampTranslateToBounds(this.imageTranslateX, this.imageTranslateY);
    this.imageTranslateX = c.x;
    this.imageTranslateY = c.y;
  }

  // ==================== 裁剪面板（官方 Canvas 取景框 + Cover + 手势） ====================

  @Builder
  CropSheetBuilder() {
    Column() {
      Stack() {
        Row().width('100%').height('100%').backgroundColor(Color.Black)

        if (this.mUserPixel && this.coverW > 0) {
          // 直接用 ImageFill + 显式宽高/位置替代 ImageFit.Cover + scale 的组合
          // 缩放通过改变 width/height 实现，避免 .scale() 与 .position() 的 transform 冲突
          Image(this.mUserPixel)
            .objectFit(ImageFit.Fill)
            .width(this.coverW * this.imageScale)
            .height(this.coverH * this.imageScale)
            .position({
              x: this.coverOffsetX + this.imageTranslateX - this.coverW * (this.imageScale - 1) / 2,
              y: this.coverOffsetY + this.imageTranslateY - this.coverH * (this.imageScale - 1) / 2
            })
            .gesture(
              GestureGroup(GestureMode.Parallel,
                PinchGesture({ fingers: 2, distance: 1 })
                  .onActionStart(() => { this.pinchStartScale = this.imageScale; })
                  .onActionUpdate((e: GestureEvent) => {
                    this.imageScale = Math.max(this.minScale, Math.min(this.maxScale, this.pinchStartScale * e.scale));
                  })
                  .onActionEnd(() => { this.snapToBounds(); }),
                PanGesture({ fingers: 1, direction: PanDirection.All, distance: 1 })
                  .onActionStart(() => {
                    this.panStartTranslateX = this.imageTranslateX;
                    this.panStartTranslateY = this.imageTranslateY;
                  })
                  .onActionUpdate((e: GestureEvent) => {
                    let c = this.clampTranslateToBounds(this.panStartTranslateX + e.offsetX, this.panStartTranslateY + e.offsetY);
                    this.imageTranslateX = c.x;
                    this.imageTranslateY = c.y;
                  })
                  .onActionEnd(() => { this.snapToBounds(); })
              )
            )
        }

        Canvas(this.mCanvasRenderingContext2D)
          .width('100%')
          .height('100%')
          .onReady(this.onCanvasReady)
          .hitTestBehavior(HitTestMode.None)
      }
      .width('100%')
      .layoutWeight(1)
      .clip(true)
      .backgroundColor('#333333')
      .onAreaChange((_: Area, n: Area) => {
        this.stackWidth = n.width as number;
        this.stackHeight = n.height as number;
        this.computeCoverLayout(n.width as number, n.height as number);
      })

      Row() {
        Button('取消').width('40%').height(48).type(ButtonType.Capsule)
          .backgroundColor('#F5F5F5').fontColor('#333')
          .onClick(() => { this.cancelCrop(); })
        Button('确认裁剪').width('40%').height(48).type(ButtonType.Capsule)
          .backgroundColor('#007AFF').fontColor(Color.White)
          .onClick(() => { this.confirmCrop(); })
      }
      .width('100%').justifyContent(FlexAlign.SpaceEvenly).padding({ top: 12, bottom: 20 })
    }
    .width('100%').height('100%')
  }

  // ==================== 编辑弹窗（官方 bindSheet） ====================

  @Builder
  EditSheetBuilder() {
    Column() {
      // 1. 标题（固定在顶部）
      Text(this.editSheetType === 'name' ? '编辑名称' : '编辑品种')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .padding({ bottom: 16 })

      // 2. 输入框（自动获取焦点）
      TextInput({
        placeholder: this.editSheetType === 'name' ? '请输入宠物名称' : '请输入品种',
        text: this.editSheetType === 'name' ? this.petName : this.petBreed
      })
        .width('100%')
        .height(48)
        .margin({ top: 10 })
        .backgroundColor(Color.White)
        .borderRadius(12)
        .padding({ left: 16 })
        .border({
          width: this.hasEditInputError() ? 1 : 0,
          color: '#FF3B30'
        })
        .onChange((v: string) => {
          if (this.editSheetType === 'name') {
            this.petName = v;
          } else {
            this.petBreed = v;
          }
        })
        .defaultFocus(true)

      // 输入验证提示（有内容但不足 2 字符时显示）
      if (this.hasEditInputError()) {
        Text('请输入至少2个字符')
          .fontSize(12)
          .fontColor('#FF3B30')
          .width('100%')
          .margin({ top: 6, left: 4 })
      }

      // 3. 弹性占位空间（键盘弹出时会被压缩，把按钮推上来）
      Blank()
        .layoutWeight(1)

      // 4. 确认按钮（始终保持在底部，键盘弹出时随面板压缩而上移）
      Button('确认')
        .width('100%')
        .height(48)
        .margin({ bottom: 20 })
        .backgroundColor(this.isEditInputValid() ? '#007AFF' : '#99C9FF')
        .fontColor(Color.White)
        .fontSize(16)
        .borderRadius(24)
        .enabled(this.isEditInputValid())
        .onClick(() => {
          this.showEditSheet = false;
        })
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 24 })
  }

  build() {
    NavDestination() {
      EditableTitleBar({
        leftIconStyle: EditableLeftIconType.Cancel,
        title: '编辑信息',
        menuItems: [{
          value: $r('sys.symbol.trash'),
          isEnabled: true,
          action: () => { this.deletePetInfo(); }
        }],
        isSaveIconRequired: true,
        onSave: () => { this.savePetInfo(); },
        onCancel: () => { this.navPathStack.pop(); },
        options: {
          backgroundColor: '#F1F3F5',
          safeAreaTypes: [SafeAreaType.SYSTEM],
          safeAreaEdges: [SafeAreaEdge.TOP]
        }
      })
      Scroll(this.scroller) {
        Column({ space: 0 }) {
        // 宠物头像卡片
        Stack() {
          if (this.mTargetPixel) {
            Image(this.mTargetPixel).width('100%').height('100%')
              .objectFit(ImageFit.Cover).borderRadius(20)
          } else {
            Text('添加宠物头像').fontSize(18).fontColor('#999')
          }
        }
        .width('100%').aspectRatio(16 / 9)
        .backgroundColor('#E0E0E0')
        .borderRadius(20).clip(true)
        .onClick(() => { this.getPictureFromAlbum(); })
        .bindSheet($$this.showCropSheet, this.CropSheetBuilder(), {
          height: SheetSize.LARGE,
          preferType: SheetType.BOTTOM,
          dragBar: false,
          showClose: true,
          title: { title: '头像裁剪', subtitle: '拖动/缩放图片调整裁剪区域' },
          maskColor: 'rgba(0,0,0,0.4)',
          backgroundColor: Color.White,
          enableOutsideInteractive: false,
          onWillDismiss: (action: DismissSheetAction) => {
            if (action.reason === DismissReason.SLIDE_DOWN) {
              return;
            }
            this.cancelCrop();
            action.dismiss();
          },
          onDisappear: () => { this.showCropSheet = false; }
        })

        // 名称 - 单独容器（点击弹窗编辑）
        Column({ space: 0 }) {
          Row() {
            Text('名称').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#333').width(72)
            Blank()
            Text(this.petName || '请填写宠物名称')
              .fontColor(this.petName ? '#333' : '#999')
              .fontSize(16)
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(16)
              .margin({ left: 8 })
              .fontColor(['#999'])
          }
          .width('100%').height(52).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
          .onClick(() => { this.editSheetType = 'name'; this.showEditSheet = true; })
        }
        .width('100%')
        .margin({ top: 12 })
        .padding({ left: 4, right: 4, top: 4, bottom: 4 })
        .borderRadius(20)
        .backgroundColor(Color.White)
        .shadow({
          radius: 17,
          color: 'rgba(0, 0, 0, 0.02)',
          offsetY: 2
        })

        // 品种
        Column({ space: 0 }) {
          Row() {
            Text('品种').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#333').width(72)
            Blank()
            Text(this.petBreed || '请填写品种')
              .fontColor(this.petBreed ? '#333' : '#999')
              .fontSize(16)
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(16)
              .margin({ left: 8 })
              .fontColor(['#999'])
          }
          .width('100%').height(52).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
          .borderRadius(20)
          .stateStyles({
            normal: { .backgroundColor(Color.White) },
            pressed: { .backgroundColor('#f5f5f5') }
          })
          .onClick(() => { this.editSheetType = 'breed'; this.showEditSheet = true; })
        }
        .width('100%')
        .padding({ left: 4, right: 4, top: 4, bottom: 4 })
        .margin({ top: 12 })
        .borderRadius(20)
        .backgroundColor(Color.White)
        .shadow({
          radius: 17,
          color: 'rgba(0, 0, 0, 0.02)',
          offsetY: 2
        })

        // 其他信息
        List() {
          ListItem().margin({ top: 3, bottom: 3 }) {
            Row() {
              Text('性别').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#333')
              Blank()
              Select(this.genderOptions)
                .selected(this.genderIndex)
                .value(this.genderValue)
                .fontColor(this.genderIndex === -1 ? '#999' : '#333')
                .onSelect((index: number, value: string) => {
                  this.genderIndex = index;
                  this.genderValue = value;
                  if (value === '未知') this.petGender = 'unknown';
                  else if (value === '雄性') this.petGender = 'male';
                  else if (value === '雌性') this.petGender = 'female';
                })
            }
            .width('100%').height(52).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
            .borderRadius(20)
            .stateStyles({
              normal: { .backgroundColor(Color.White) },
              pressed: { .backgroundColor('#f5f5f5') }
            })
          }

          ListItem().margin({ top: 3, bottom: 3 }) {
            Row() {
              Text('是否绝育').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#333')
              Blank()
              Select(this.neuteredOptions)
                .selected(this.neuteredIndex)
                .value(this.neuteredValue)
                .fontColor(this.neuteredIndex === -1 ? '#999' : '#333')
                .onSelect((index: number, value: string) => {
                  this.neuteredIndex = index;
                  this.neuteredValue = value;
                  if (value === '未知') this.petNeutered = 'unknown';
                  else if (value === '已绝育') this.petNeutered = 'neutered';
                  else if (value === '未绝育') this.petNeutered = 'not_neutered';
                })
            }
            .width('100%').height(52).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
            .borderRadius(20)
            .stateStyles({
              normal: { .backgroundColor(Color.White) },
              pressed: { .backgroundColor('#f5f5f5') }
            })
          }

        }
        .width('100%')
        .margin({ top: 12 })
        .padding({ left: 4, right: 4, top: 4, bottom: 4 })
        .borderRadius(20)
        .backgroundColor(Color.White)
        .shadow({
          radius: 17,
          color: 'rgba(0, 0, 0, 0.02)',
          offsetY: 2
        })

        // 日期选择容器
        Column({ space: 0 }) {
          Row() {
            Text('出生日期').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#333')
            Blank()
            Text(this.petBirthday || '请选择日期')
              .fontColor(this.petBirthday ? '#333' : '#999')
              .fontSize(16)
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(16)
              .margin({ left: 8 })
              .fontColor(['#999'])
          }
          .width('100%').height(52).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
          .margin({ top: 3, bottom: 3 })
          .borderRadius(20)
          .stateStyles({
            normal: { .backgroundColor(Color.White) },
            pressed: { .backgroundColor('#f5f5f5') }
          })
          .onClick(() => { this.showDatePicker('birthday'); })

          Row() {
            Text('到家日期').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#333')
            Blank()
            Text(this.petArrivalDate || '请选择日期')
              .fontColor(this.petArrivalDate ? '#333' : '#999')
              .fontSize(16)
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(16)
              .margin({ left: 8 })
              .fontColor(['#999'])
          }
          .width('100%').height(52).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
          .margin({ top: 3, bottom: 3 })
          .borderRadius(20)
          .stateStyles({
            normal: { .backgroundColor(Color.White) },
            pressed: { .backgroundColor('#f5f5f5') }
          })
          .onClick(() => { this.showDatePicker('arrival'); })
        }
        .width('100%')
        .padding({ left: 4, right: 4, top: 4, bottom: 4 })
        .margin({ top: 12 })
        .borderRadius(20)
        .backgroundColor(Color.White)
        .shadow({
          radius: 17,
          color: 'rgba(0, 0, 0, 0.02)',
          offsetY: 2
        })
      }
      // ⚠️ 需要 .height('100%') 和 .justifyContent(FlexAlign.Start) 配合使用：
      // Scroll 使用 .layoutWeight(1) 填满 NavDestination 剩余空间，若 Column
      // 不设 height('100%')，则其高度仅包裹内容；当内容短于视口时，ArkUI 的
      // Scroll 会让子元素垂直居中，导致内容上方产生空白。同时设置
      // justifyContent(FlexAlign.Start) 确保内容始终从顶部排列。
      .width('100%').height('100%').padding({ left: 16, right: 16, top: 0, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
      .justifyContent(FlexAlign.Start)
      .bindSheet($$this.showEditSheet, this.EditSheetBuilder(), {
        height: SheetSize.LARGE,
        detents: [SheetSize.LARGE],
        keyboardAvoidMode: SheetKeyboardAvoidMode.RESIZE_ONLY,
        preferType: SheetType.BOTTOM,
        dragBar: true,
        maskColor: 'rgba(0,0,0,0.4)',
        backgroundColor: '#F1F3F5',
        showClose: true,
      })
    }
    .layoutWeight(1)
    .width('100%')
    .edgeEffect(EdgeEffect.Spring)
    .clip(true)
  }
  // ⚠️ 不要在此处添加 .expandSafeArea！EditableTitleBar 内部已通过 options
  // 处理顶部安全区域(safeAreaTypes/safeAreaEdges)，若再在 NavDestination 上设置会导致
  // 安全区域重复叠加，在标题栏下方产生多余空白。
  //
  // 标题栏方案说明：
  // 1. 此处 .hideTitleBar(true) 隐藏 NavDestination 自带标题栏，改用自定义
  //    EditableTitleBar 组件作为页面标题栏。
  // 2. 同时需在 Index.ets 的 Navigation 上将 title 设置为条件空字符串
  //    (navPathStack.size() > 0 ? '')，防止 Navigation 自身标题栏与
  //    EditableTitleBar 形成双标题栏。
  // 3. 两处必须配合使用，缺一不可：若此处不 hideTitleBar 则 EditableTitleBar
  //    与 NavDestination 标题栏重叠；若 Index 不隐藏 Navigation 标题栏则
  //    Navigation 标题栏与 EditableTitleBar 重叠。
  .hideTitleBar(true)
  .backgroundColor('#F1F3F5')
  }
}
