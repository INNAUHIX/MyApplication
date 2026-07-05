import { BillManageModel, billManageSheetBuilder } from 'bill_manage';

/**
 * AccountBookEntry — 记账本二级页面
 * 使用官方 NavDestination 标准方案
 */

@Component
export struct AccountBookEntry {
  navPathStack: NavPathStack = new NavPathStack();
  @State selectedDate: Date = new Date();

  // ── 记一笔弹窗状态 ──
  @State showSheet: boolean = false;

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.TopStart }) {
        Column() {
          // ── 年月选择卡片 ──
          Column() {
            // 左上角年月 + 下拉箭头图标
            Row() {
              Text(this.formatYearMonth(this.selectedDate))
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor('#333')
              SymbolGlyph($r('sys.symbol.arrowtriangle_down_fill'))
                .fontSize(14)
                .fontColor(['#333'])
                .margin({ left: 4 })
            }
            .alignSelf(ItemAlign.Start)

            // 本月支出 / 本月收入
            Row({ space: 32 }) {
              Column({ space: 4 }) {
                Text('¥0.00')
                  .fontSize(20)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#1A1A1A')
                Text('本月支出')
                  .fontSize(13)
                  .fontColor('#999')
              }
              Column({ space: 4 }) {
                Text('¥0.00')
                  .fontSize(20)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#1A1A1A')
                Text('本月收入')
                  .fontSize(13)
                  .fontColor('#999')
              }
            }
            .margin({ top: 12 })
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(16)
          .onClick(() => {
            this.showDatePicker();
          })
        }
        .padding(16)
        .width('100%')

        // 右下角添加按钮（与首页完全一致）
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
          this.showSheet = true;
        })
      }
      .width('100%')
      .height('100%')
      .bindSheet($$this.showSheet,
        billManageSheetBuilder({
          initBill: undefined,
          handleConfirm: (data: BillManageModel) => {
            console.info('账单保存成功:', JSON.stringify(data));
            this.showSheet = false;
          },
          handleResourceManage: () => {
            console.info('打开分类管理');
          },
        }), {
          detents: [SheetSize.FIT_CONTENT],
          title: { title: '记一笔' },
          preferType: SheetType.BOTTOM,
        })
    }
    .title('记账本')
    .backgroundColor('#F1F3F5')
  }

  // ── 所有自定义弹窗内容已删除，改用 bill_manage 官方 BillManageSheet ──

  formatYearMonth(date: Date): string {
    return `${date.getFullYear()}年${String(date.getMonth() + 1).padStart(2, '0')}月`;
  }

  private showDatePicker() {
    DatePickerDialog.show({
      start: new Date('2000-1-1'),
      end: new Date('2030-12-31'),
      selected: this.selectedDate,
      lunar: false,
      onAccept: (value: DatePickerResult) => {
        this.selectedDate = new Date(value.year, value.month!, value.day!);
      }
    });
  }
}
