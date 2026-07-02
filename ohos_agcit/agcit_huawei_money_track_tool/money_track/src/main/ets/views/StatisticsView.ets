import { MoneyTrackHeader } from '../components/base/CommonHeader';
import { ChartSummary } from '../components/charts/ChartSummary';
import { HomeVM } from '../viewmodels/HomeVM';
import { contextUtil } from '../utils/ContextUtil';

@Builder
export function buildStatisticsView() {
  StatisticsView()
}

@Entry
@ComponentV2
export struct StatisticsView {
  @Local
  stack: NavPathStack = new NavPathStack()
  vm: HomeVM = new HomeVM();

  aboutToAppear(): void {
    contextUtil.setUiContext(this.getUIContext())
  }

  build() {
    NavDestination() {
      Column() {
        MoneyTrackHeader({ title: '统计', stack: this.stack })
        // 内容区域 — 施加正确内边距（与记账页 HomeView 一致）
        Column() {
          ChartSummary({
            vm: this.vm,
          })
        }
        .width('100%')
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .padding({
          left: $r('app.string.space_l'),
          right: $r('app.string.space_l'),
        })
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)
      .backgroundColor($r('app.color.system_color_background_auxiliary'))
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM]);
    }
    .onReady(async (context) => {
      this.stack = context.pathStack;
      await this.vm.initData(context.pathStack);
    })
    .hideTitleBar(true)
    .title('统计')
    .onBackPressed(() => {
      this.stack.pop(1);
      return true;
    });
  }
}
