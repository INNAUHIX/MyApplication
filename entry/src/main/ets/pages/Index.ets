import { SymbolGlyphModifier } from '@kit.ArkUI';
import { HdsTabs, HdsTabsController, hdsMaterial } from '@kit.UIDesignKit';
import { HomePage } from './HomePage';
import { ProfilePage } from './ProfilePage';
import { BannerDetail } from './BannerDetail';
import { HomeView, BillDetailPage, BillByResourceView, StatisticsView } from 'money_track';
import dataPreferences from '@ohos.data.preferences';

@Entry
@Component
struct Index {
  @State private currentIndex: number = 0;
  @State private materialType: number = hdsMaterial.MaterialType.ADAPTIVE;
  @State private materialLevel: number = hdsMaterial.MaterialLevel.ADAPTIVE;
  private controller: HdsTabsController = new HdsTabsController();
  private navPathStack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    const supportedTypes = hdsMaterial.getSystemMaterialTypes();
    if (supportedTypes.indexOf(hdsMaterial.MaterialType.IMMERSIVE) >= 0) {
      this.materialType = hdsMaterial.MaterialType.IMMERSIVE;
      this.materialLevel = hdsMaterial.MaterialLevel.EXQUISITE;
    }
    // 预初始化 AppStorage key，确保 HomePage 的 @StorageProp 能正确绑定
    AppStorage.setOrCreate('petInfo', '');
    AppStorage.setOrCreate('petList', '[]');
    // 启动时从持久化存储加载上次保存的宠物信息
    this.loadSavedPetInfo();
  }

  /**
   * 从 preferences 加载已持久化的宠物信息到 AppStorage
   */
  private async loadSavedPetInfo(): Promise<void> {
    try {
      const context = getContext(this);
      const preferences = await dataPreferences.getPreferences(context, 'petInfoStore');
      const savedData = (await preferences.get('petInfo', '')) as string;
      if (savedData) {
        AppStorage.set('petInfo', savedData);
        console.info('Index', '已从持久化存储恢复宠物信息');
      }
      // 加载多宠列表
      const savedList = (await preferences.get('petList', '[]')) as string;
      if (savedList && savedList !== '[]') {
        AppStorage.set('petList', savedList);
        console.info('Index', '已从持久化存储恢复宠物列表');
      }
    } catch (e) {
      console.error('Index', '加载持久化数据失败: ' + JSON.stringify(e));
    }
  }

  @Builder
  PageMap(name: string, param: Object) {
    if (name === 'BannerDetail') {
      BannerDetail({
        bannerParam: param as Record<string, Object>,
        navPathStack: this.navPathStack
      })
    } else if (name === 'MoneyTrackPage') {
      HomeView()
    } else if (name === 'BillDetailPage') {
      BillDetailPage()
    } else if (name === 'BillByResourcePage') {
      BillByResourceView()
    } else if (name === 'StatisticsPage') {
      StatisticsView()
    }
  }

  build() {
    Column() {
      Navigation(this.navPathStack) {
        // 底部 Tab 导航：首页 + 我的（HdsTabs 沉浸光感 + 悬浮样式）
        HdsTabs({ controller: this.controller, index: this.currentIndex }) {
          TabContent() {
            HomePage({ navPathStack: this.navPathStack })
          }
            .tabBar(new BottomTabBarStyle({
              normal: new SymbolGlyphModifier($r('sys.symbol.house_fill'))
                .fontColor([$r('sys.color.ohos_id_color_secondary')]),
              selected: new SymbolGlyphModifier($r('sys.symbol.house_fill'))
                .fontColor([$r('sys.color.ohos_id_color_activated')])
            }, '首页'))

          TabContent() {
            ProfilePage()
          }
            .tabBar(new BottomTabBarStyle({
              normal: new SymbolGlyphModifier($r('sys.symbol.person_crop_circle_fill_1'))
                .fontColor([$r('sys.color.ohos_id_color_secondary')]),
              selected: new SymbolGlyphModifier($r('sys.symbol.person_crop_circle_fill_1'))
                .fontColor([$r('sys.color.ohos_id_color_activated')])
            }, '我的'))
        }
          .barOverlap(true)
          .barPosition(BarPosition.End)
          .vertical(false)
          .barFloatingStyle({
            barBottomMargin: 0,
            gradientMask: {
              maskColor: '#66F1F3F5',
              maskHeight: 80
            },
            systemMaterialEffect: {
              materialType: this.materialType,
              materialLevel: this.materialLevel
            }
          })
          .onChange((index: number) => {
            this.currentIndex = index;
          })
      }
        // 当有 NavDestination（如 BannerDetail）被 push 时，Navigation 标题栏仍会显示在
        // 顶部，与 NavDestination 内的自定义标题栏（EditableTitleBar）形成"双标题栏"。
        // 解决方案：navPathStack 非空时设为空字符串，隐藏 Navigation 自身标题栏。
        .title(this.navPathStack.size() > 0 ? '' : (this.currentIndex === 0 ? '首页' : '我的'))
        .titleMode(NavigationTitleMode.Mini)
        .hideBackButton(true)
        .navDestination(this.PageMap)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F1F3F5')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
