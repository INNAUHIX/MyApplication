import { BillItem } from './BillCardItem';
import { SwipeableBillItem } from './SwipeableBillItem';
import dayjs from 'dayjs';
import { BalanceChangeType } from '../commons/Enums';
import { DailyBillGroupModel } from '../commons/Models';
import { BillCardItem } from '../commons/Types';
import { BillConstants } from '../commons/Constants';

@Preview
@ComponentV2
export struct BillCard {
  @Param
  card: DailyBillGroupModel = new DailyBillGroupModel();
  @Param
  cardBgColor: ResourceColor = Color.Red;
  @Param
  showSummary: boolean = true;
  @Param
  headerFontSize: Length = BillConstants.FONT_SIZE_12;
  @Param
  headerFontColor: ResourceColor = BillConstants.FONT_COLOR_LEVEL1;
  @Param
  deleteButtonFontSize: Length = BillConstants.FONT_SIZE_14;
  @Param
  deleteButtonFontColor: ResourceColor = BillConstants.FONT_COLOR_1_INVERT;
  @Param
  deleteButtonBgColor: ResourceColor = BillConstants.WARNING_COLOR;
  @Param
  emptyNoteSize: Length = BillConstants.FONT_SIZE_14;
  @Param
  emptyNoteColor: ResourceColor = BillConstants.FONT_COLOR_LEVEL2;
  @Param
  dividerColor: ResourceColor = BillConstants.DIVIDER_COLOR;
  @Param
  showOperation: boolean = true;
  @Param
  showAsset: boolean = true;
  @Event
  handleDelete: (id: number) => void;
  @Event
  handleEdit: (item: BillCardItem) => void;
  @Event
  handleClickItem: (id: BillCardItem) => void;

  @Computed
  get dateLabel() {
    return this.card.dateStr ? dayjs(this.card.dateStr).format('MM月DD日') : '';
  }

  @Computed
  get totalIncome() {
    const incomeList = this.card.list.filter((item) => item.type === BalanceChangeType.INCOME);
    return incomeList.reduce((a, item) => a + item.amount, 0) ?? 0;
  }

  @Computed
  get totalExpense() {
    const expenseList = this.card.list.filter((item) => item.type === BalanceChangeType.EXPENSE);
    return expenseList.reduce((a, item) => a + item.amount, 0) ?? 0;
  }

  build() {
    Column() {
      Column() {
        // 蓝色容器：包裹日期和收支摘要，从红色容器顶部延伸至第一张账单卡片
        Column() {
          Row() {
            Text() {
              Span(this.dateLabel);
            }
            .cardHeaderStyle(this.headerFontSize, this.headerFontColor)
            .layoutWeight(1);

            if (this.showSummary) {
              Text() {
                Span('收：');
                Span(this.totalIncome.toFixed(2));
                Span(' ').letterSpacing(6);
                Span('支: ');
                Span(this.totalExpense.toFixed(2));
              }.cardHeaderStyle(this.headerFontSize, this.headerFontColor);
            }
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween);
        }
        .width('100%')
        .backgroundColor('#4A90D9')
        .padding({ top: 12, bottom: 16 });

        if (this.card.list.length) {
          List() {
            ForEach(this.card.list, (item: BillCardItem) => {
              if (this.showOperation) {
                SwipeableBillItem({
                  item: item,
                  showAsset: this.showAsset,
                  handleEdit: (billItem: BillCardItem) => {
                    this.handleEdit?.(billItem);
                  },
                  handleDelete: (id: number) => {
                    this.handleDelete?.(id);
                  },
                  handleClick: (billItem: BillCardItem) => {
                    this.handleClickItem?.(billItem);
                  },
                });
              } else {
                ListItem() {
                  BillItem({
                    billItem: item,
                  });
                }
                .onClick(() => {
                  this.handleClickItem?.(item);
                });
              }
            }, (item: BillCardItem) => item.transactionId.toString());
          }
        } else {
          Column() {
            Image($r('app.media.ic_empty_asset_bill'))
              .width(80)
              .height(80);
            Text('暂无记录')
              .fontSize(this.emptyNoteSize)
              .fontColor(this.emptyNoteColor);
          }
          .width('100%');
        }
      }
      .alignItems(HorizontalAlign.Start)
      .backgroundColor(this.cardBgColor)
      .borderRadius(16)
      .clip(true)
      .width('100%')
      .padding({ bottom: 12 });
    };

  }

}

@Extend(Text)
function cardHeaderStyle(size: Length, color: ResourceColor) {
  .fontSize(size)
  .fontColor(color)
  .fontWeight(FontWeight.Regular);
}