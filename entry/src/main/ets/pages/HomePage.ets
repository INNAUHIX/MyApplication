import { display } from '@kit.ArkUI';

// ═══════════════════════════════════════════════════════════════
// 【稳定代码】PetCard 接口 — 宠物数据模型，勿删勿改
// ═══════════════════════════════════════════════════════════════
interface PetCard {
  name: string;
  breed: string;
  gender: string;
  neutered: string;
  birthday: string;
  arrivalDate: string;
  imagePath: string;
}

// ═══════════════════════════════════════════════════════════════
// 【稳定代码】HomePage 组件 — 主页入口，勿删勿改
// ═══════════════════════════════════════════════════════════════
@Component
export struct HomePage {
  navPathStack: NavPathStack = new NavPathStack();

  // ── 状态管理：从 AppStorage 读取宠物数据，@Watch 监听变化触发重新解析 ──
  @StorageLink('petInfo') petInfo: string = '';                     // 旧单宠模式（保留以兼容 BannerDetail）

  @StorageLink('petList') @Watch('onPetListChange') petListStr: string = '[]';  // 多宠列表 JSON 字符串

  @State petList: PetCard[] = [];                                   // 解析后的多宠数组

  // ── 布局参数 ──
  @State cardWidth: number = 358;
  @State bannerWidth: number = 390;

  // ══════════════════════════════════════════════════════════
  // 生命周期 & 回调（稳定代码）
  // ══════════════════════════════════════════════════════════
  /**
   * 组件即将出现回调 — 初始化解析宠物列表 & 计算自适应布局宽
   */
  aboutToAppear(): void {
    this.parsePetList();
    this.calculateCardWidth();
  }

  /**
   * 多宠列表变化监听 — 重新解析 petListStr JSON 并更新 petList
   */
  onPetListChange(): void {
    this.parsePetList();
  }

  // ══════════════════════════════════════════════════════════
  // 数据解析方法
  // ══════════════════════════════════════════════════════════
  /**
   * 解析多宠列表 JSON → petList 数组（用于 UI 渲染）
   */
  private parsePetList(): void {
    try {
      const list: PetCard[] = JSON.parse(this.petListStr);
      this.petList = list;
    } catch {
      this.petList = [];
    }
  }

  // ══════════════════════════════════════════════════════════
  // 实用方法（稳定代码）
  // ══════════════════════════════════════════════════════════
  private calcCompanionDays(arrivalDate: string): string {
    if (!arrivalDate) return '';
    try {
      const arrival = new Date(arrivalDate);
      const now = new Date();
      const diffDays = Math.floor((now.getTime() - arrival.getTime()) / (1000 * 60 * 60 * 24));
      if (diffDays < 0) return '刚到家';
      if (diffDays < 30) return `已陪伴 ${diffDays} 天`;
      const months = Math.floor(diffDays / 30);
      const days = diffDays % 30;
      if (months < 12) return `已陪伴 ${months} 个月${days > 0 ? ' ' + days + '天' : ''}`;
      const years = Math.floor(months / 12);
      const remMonths = months % 12;
      return `已陪伴 ${years} 年${remMonths > 0 ? ' ' + remMonths + '个月' : ''}`;
    } catch {
      return '';
    }
  }

  private calculateCardWidth(): void {
    try {
      const displayInfo = display.getDefaultDisplaySync();
      const screenWidthVp = px2vp(displayInfo.width);
      // Banner 宽度 = 屏幕宽度 - 32vp（再减16vp）
      this.bannerWidth = screenWidthVp - 32;
      // 轮播卡片宽度 = 屏幕宽度
      this.cardWidth = screenWidthVp;
    } catch {
      // 保持默认值
    }
  }

  // ══════════════════════════════════════════════════════════
  // UI 构建（稳定代码 — 勿删勿改）
  // ══════════════════════════════════════════════════════════
  build() {
    Stack() {
      Column() {
        // ── Banner 三态：无宠物 / 1只 / 2+只轮播 ──
        if (this.petList.length === 0) {
          // 无宠物：占位卡片
          Stack() {
            Text('点击添加')
              .fontSize(18)
              .fontColor('#999')
          }
          .width(this.cardWidth)
          .aspectRatio(16 / 9)
          .backgroundColor('#E0E0E0')
          .borderRadius(20)
          .clip(true)
          .onClick(() => {
            const param: Record<string, Object> = { 'editMode': false, 'editIndex': -1 };
            this.navPathStack.pushPath({ name: 'BannerDetail', param: param });
          })
        } else {
          // 1+ 只宠物：Swiper 轮播
          Swiper() {
            ForEach(this.petList, (pet: PetCard, index: number) => {
              Stack() {
                Image('file://' + pet.imagePath)
                  .width('100%')
                  .height('100%')
                  .objectFit(ImageFit.Cover)

                  // 底部渐变遮罩
                Column() {}
                  .width('100%')
                  .height('55%')
                  .position({ bottom: 0 })
                  .linearGradient({
                    direction: GradientDirection.Bottom,
                    repeating: false,
                    colors: [
                      ['rgba(0,0,0,0)', 0.0],
                      ['rgba(0,0,0,0.2)', 0.45],
                      ['rgba(0,0,0,0.45)', 0.75],
                      ['rgba(0,0,0,0.7)', 1.0]
                    ]
                  })

                // 左下角文字
                Column({ space: 6 }) {
                  Text(pet.name)
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color.White)
                  Text(this.calcCompanionDays(pet.arrivalDate))
                    .fontSize(13)
                    .fontColor(Color.White)
                    .opacity(0.85)
                }
                .alignItems(HorizontalAlign.Start)
                .width('100%')
                .padding({ left: 12, bottom: 10 })
                .position({ bottom: 0 })
              }
              .width(this.cardWidth)
              .aspectRatio(16 / 9)
              .backgroundColor('#E0E0E0')
              .borderRadius(20)
              .clip(true)
              .onClick(() => {
                const param: Record<string, Object> = { 'editMode': true, 'editIndex': index };
                this.navPathStack.pushPath({ name: 'BannerDetail', param: param });
              })
            })
          }
          .width('100%')
          .height(this.cardWidth * 9 / 16)
          .displayCount(1)
          .itemSpace(8)
          .prevMargin(8)
          .nextMargin(8)
          .indicator(false)
          .loop(false)
          .clip(false)
          .cachedCount(3)
        }

        // ── 功能区：账单记录 & 体重记录 ──
        Row({ space: 12 }) {
          // 账单记录
          Stack() {
            Column({ space: 6 }) {
              Text('📋')
                .fontSize(28)
              Text('账单记录')
                .fontSize(14)
                .fontColor('#333')
            }
          }
          .layoutWeight(1)
          .aspectRatio(1.0)
          .backgroundColor(Color.White)
          .borderRadius(20)
          .onClick(() => {
            this.navPathStack.pushPath({ name: 'MoneyTrackPage', param: null });
          })

          // 体重记录
          Stack() {
            Column({ space: 6 }) {
              Text('⚖️')
                .fontSize(28)
              Text('体重记录')
                .fontSize(14)
                .fontColor('#333')
            }
          }
          .layoutWeight(1)
          .aspectRatio(1.0)
          .backgroundColor(Color.White)
          .borderRadius(20)
          .onClick(() => {
            // TODO: 跳转到体重记录页面
          })
        }
        .width(this.bannerWidth)
        .alignItems(VerticalAlign.Center)
        .justifyContent(FlexAlign.SpaceBetween)

        // ── 记账本（独立卡片，和体重记录一样大） ──
        Row({ space: 12 }) {
          Stack() {
            Text('记账本')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333')
              .padding({ top: 16, left: 16 })
              .alignSelf(ItemAlign.Start)
          }
          .layoutWeight(1)
          .aspectRatio(1.0)
          .backgroundColor(Color.White)
          .borderRadius(20)
          .alignContent(Alignment.TopStart)
          .onClick(() => {
            this.navPathStack.pushPath({ name: 'AccountBookEntry', param: null });
          })
          Blank()
            .layoutWeight(1)
        }
        .width(this.bannerWidth)
        .margin({ top: 12 })

      }
      .width('100%')
      .height('100%')

      // 右下角快速添加按钮
      Button() {
        SymbolGlyph($r('sys.symbol.plus'))
          .fontSize(28)
          .fontColor([Color.White])
      }
      .width(60)
      .height(60)
      .borderRadius(30)
      .backgroundColor('#007AFF')
      .position({ bottom: 80, right: 16 })
      .onClick(() => {
        if (this.petList.length >= 4) {
          AlertDialog.show({
            title: '已达上限',
            message: '最多只能添加 4 只宠物',
            confirm: { value: '知道了', fontColor: '#007AFF', action: () => {} }
          });
          return;
        }
        // + 按钮始终进入新增模式（空白表单）
        const param: Record<string, Object> = { 'editMode': false, 'editIndex': -1 };
        this.navPathStack.pushPath({ name: 'BannerDetail', param: param });
      })
    }
    .width('100%')
    .height('100%')
  }
}
