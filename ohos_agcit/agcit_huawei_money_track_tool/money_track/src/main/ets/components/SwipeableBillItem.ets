import { BillItem } from './BillCardItem';
import { BillCardItem } from '../commons/Types';
import { BillConstants } from '../commons/Constants';
import { ComponentContent } from '@kit.ArkUI';

class SwipeMenuParams {
  item?: BillCardItem;
  handleEdit: (item: BillCardItem) => void = () => {};
  handleDelete: (id: number) => void = () => {};

  constructor(item?: BillCardItem, handleEdit?: (item: BillCardItem) => void,
    handleDelete?: (id: number) => void) {
    this.item = item;
    this.handleEdit = handleEdit ?? (() => {});
    this.handleDelete = handleDelete ?? (() => {});
  }
}

@Builder
function swipeActionMenuBuilder(params: SwipeMenuParams) {
  Row({ space: 12 }) {
    Button() {
      SymbolGlyph($r('sys.symbol.square_and_pencil_fill'))
        .fontSize(20)
        .fontColor([Color.White]);
    }
    .type(ButtonType.Circle)
    .width(44)
    .height(44)
    .backgroundColor('#317aff')
    .onClick(() => {
      if (params.item) {
        params.handleEdit(params.item);
      }
    });

    Button() {
      SymbolGlyph($r('sys.symbol.trash_fill'))
        .fontSize(20)
        .fontColor([Color.White]);
    }
    .type(ButtonType.Circle)
    .width(44)
    .height(44)
    .backgroundColor(BillConstants.WARNING_COLOR)
    .onClick(() => {
      if (params.item) {
        params.handleDelete(params.item.transactionId);
      }
    });
  }
  .padding(12)
  .height(68);
}

@ComponentV2
export struct SwipeableBillItem {
  @Param @Require
  item: BillCardItem;
  @Param
  showAsset: boolean = true;
  @Event
  handleEdit: (item: BillCardItem) => void;
  @Event
  handleDelete: (id: number) => void;
  @Event
  handleClick: (item: BillCardItem) => void;

  private swipeMenuContent?: ComponentContent<SwipeMenuParams>;

  aboutToAppear(): void {
    this.swipeMenuContent = new ComponentContent(
      this.getUIContext(),
      wrapBuilder(swipeActionMenuBuilder),
      new SwipeMenuParams(this.item, (item) => { this.handleEdit?.(item); },
        (id: number) => { this.handleDelete?.(id); })
    );
  }

  build() {
    ListItem() {
      BillItem({
        billItem: this.item,
        showAsset: this.showAsset,
      });
    }
    .onClick(() => {
      this.handleClick?.(this.item);
    })
    .swipeAction({
      end: {
        builderComponent: this.getSwipeMenuContent(),
        actionAreaDistance: 80,
      }
    });
  }

  getSwipeMenuContent(): ComponentContent<SwipeMenuParams> | undefined {
    this.swipeMenuContent?.update(new SwipeMenuParams(this.item,
      (item) => { this.handleEdit?.(item); },
      (id: number) => { this.handleDelete?.(id); }
    ));
    return this.swipeMenuContent;
  }
}
