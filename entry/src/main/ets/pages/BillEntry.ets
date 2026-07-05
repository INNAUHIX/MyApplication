/**
 * BillEntry — 账单二级页面
 * 内部使用 Tabs 切换：📋 明细 / 📊 统计
 * 纯自包含实现，无外部依赖，方便后期逐步替换
 */

// ═══════════════════════════════════════════════════════════════
// 数据类型定义
// ═══════════════════════════════════════════════════════════════
interface BillItem {
  id: number;
  type: string;
  category: string;
  categoryIcon: string;
  amount: number;
  note: string;
  date: string;
}

interface DailyBillGroup {
  date: string;
  label: string;
  totalExpense: number;
  totalIncome: number;
  items: BillItem[];
}

interface CategoryStat {
  icon: string;
  name: string;
  amount: number;
  ratio: number;
}

interface CategoryMap {
  icon: string;
  amount: number;
}

interface SummaryData {
  totalExpense: number;
  totalIncome: number;
}

interface IncomeItem {
  icon: string;
  name: string;
  amount: number;
}

// ═══════════════════════════════════════════════════════════════
// 示例数据
// ═══════════════════════════════════════════════════════════════
const COLOR_PALETTE: ResourceColor[] = ['#E74C3C', '#3498DB', '#2ECC71', '#F39C12', '#9B59B6', '#1ABC9C', '#E67E22', '#34495E'];

function generateSampleData(): DailyBillGroup[] {
  return [
    {
      date: '2026-07-02',
      label: '今天',
      totalExpense: 128.5,
      totalIncome: 0,
      items: [
        { id: 1, type: 'expense', category: '餐饮', categoryIcon: '🍜', amount: 45, note: '午餐', date: '12:30' },
        { id: 2, type: 'expense', category: '交通', categoryIcon: '🚌', amount: 8.5, note: '地铁', date: '08:15' },
        { id: 3, type: 'expense', category: '购物', categoryIcon: '🛒', amount: 75, note: '超市采购', date: '18:20' },
      ]
    },
    {
      date: '2026-07-01',
      label: '昨天',
      totalExpense: 320,
      totalIncome: 5000,
      items: [
        { id: 4, type: 'income', category: '工资', categoryIcon: '💰', amount: 5000, note: '7月工资', date: '10:00' },
        { id: 5, type: 'expense', category: '餐饮', categoryIcon: '🍜', amount: 120, note: '朋友聚餐', date: '19:30' },
        { id: 6, type: 'expense', category: '娱乐', categoryIcon: '🎬', amount: 80, note: '看电影', date: '20:00' },
        { id: 7, type: 'expense', category: '交通', categoryIcon: '🚌', amount: 120, note: '打车', date: '22:15' },
      ]
    },
    {
      date: '2026-06-30',
      label: '6月30日',
      totalExpense: 256,
      totalIncome: 0,
      items: [
        { id: 8, type: 'expense', category: '餐饮', categoryIcon: '🍜', amount: 36, note: '早餐', date: '08:00' },
        { id: 9, type: 'expense', category: '购物', categoryIcon: '🛒', amount: 200, note: '日用品', date: '15:00' },
        { id: 10, type: 'expense', category: '通讯', categoryIcon: '📱', amount: 20, note: '话费', date: '11:30' },
      ]
    }
  ];
}

function getCategoryStats(items: BillItem[]): CategoryStat[] {
  const map: Record<string, CategoryMap> = {};
  let total = 0;
  for (let i = 0; i < items.length; i++) {
    const item = items[i];
    if (item.type === 'expense') {
      if (!map[item.category]) {
        const cm: CategoryMap = { icon: item.categoryIcon, amount: 0 };
        map[item.category] = cm;
      }
      map[item.category].amount += item.amount;
      total += item.amount;
    }
  }
  const keys: string[] = Object.keys(map);
  const result: CategoryStat[] = [];
  for (let i = 0; i < keys.length; i++) {
    const key = keys[i];
    const v = map[key];
    const cs: CategoryStat = {
      icon: v.icon,
      name: key,
      amount: v.amount,
      ratio: total > 0 ? v.amount / total : 0
    };
    result.push(cs);
  }
  result.sort((a: CategoryStat, b: CategoryStat) => {
    return b.amount - a.amount;
  });
  return result;
}

// ═══════════════════════════════════════════════════════════════
// 主页面
// ═══════════════════════════════════════════════════════════════
@Component
export struct BillEntry {
  navPathStack: NavPathStack = new NavPathStack();
  @State currentSubTab: number = 0;
  @State sampleData: DailyBillGroup[] = generateSampleData();
  @State filterDateLabel: string = '2026年7月';
  @State filterTypeLabel: string = '全部类型';
  @State statViewType: number = 0;

  /** 计算明细页的收支汇总 */
  getSummary(): SummaryData {
    let totalExpense = 0;
    let totalIncome = 0;
    const list = this.sampleData;
    for (let i = 0; i < list.length; i++) {
      const items = list[i].items;
      for (let j = 0; j < items.length; j++) {
        const item = items[j];
        if (item.type === 'expense') {
          totalExpense += item.amount;
        } else {
          totalIncome += item.amount;
        }
      }
    }
    const sd: SummaryData = { totalExpense, totalIncome };
    return sd;
  }

  /** 返回结余文本 */
  getBalanceText(): string {
    const s = this.getSummary();
    const b = s.totalIncome - s.totalExpense;
    return `¥${b.toFixed(2)}`;
  }

  /** 返回结余颜色 */
  getBalanceColor(): ResourceColor {
    const s = this.getSummary();
    return (s.totalIncome - s.totalExpense) >= 0 ? '#27AE60' : '#E74C3C';
  }

  /** 计算统计页的分类数据 */
  getChartData(): CategoryStat[] {
    const allItems: BillItem[] = [];
    const list = this.sampleData;
    for (let i = 0; i < list.length; i++) {
      const items = list[i].items;
      for (let j = 0; j < items.length; j++) {
        allItems.push(items[j]);
      }
    }
    return getCategoryStats(allItems);
  }

  /** 返回分类统计数据列表（供 @Builder 使用） */
  getStatsList(): CategoryStat[] {
    return this.getChartData();
  }

  /** 计算总支出 */
  getTotalExpenseNum(): number {
    const stats = this.getChartData();
    let total = 0;
    for (let i = 0; i < stats.length; i++) {
      total += stats[i].amount;
    }
    return total;
  }

  /** 计算统计页的收入数据 */
  getIncomeItems(): IncomeItem[] {
    const result: IncomeItem[] = [];
    const list = this.sampleData;
    for (let i = 0; i < list.length; i++) {
      const items = list[i].items;
      for (let j = 0; j < items.length; j++) {
        const item = items[j];
        if (item.type === 'income') {
          const ii: IncomeItem = { icon: item.categoryIcon, name: item.category, amount: item.amount };
          result.push(ii);
        }
      }
    }
    return result;
  }

  build() {
    Column() {
      // ── 顶部导航栏 ──
      Row() {
        Text('<')
          .fontSize(22)
          .fontColor('#007AFF')
          .fontWeight(FontWeight.Bold)
          .width(32)
          .height(32)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.navPathStack.pop();
          });
        Text('账单记录')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .margin({ left: 4 });
        Blank();
      }
      .width('100%')
      .height(48)
      .padding({ left: 8, right: 16 })
      .backgroundColor(Color.White)
      .alignItems(VerticalAlign.Center)

      // ── 子 Tab 切换 ──
      Row() {
        this.tabItem('📋  明细', 0);
        this.tabItem('📊  统计', 1);
      }
      .width('100%')
      .height(40)
      .backgroundColor(Color.White)
      .padding({ left: 16, right: 16 })

      // ── Tab 内容 ──
      if (this.currentSubTab === 0) {
        this.detailTabBuilder();
      } else {
        this.statisticsTabBuilder();
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F1F3F5')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
  }

  @Builder
  tabItem(label: string, index: number) {
    Column() {
      Text(label)
        .fontSize(15)
        .fontColor(this.currentSubTab === index ? '#007AFF' : '#666')
        .fontWeight(this.currentSubTab === index ? FontWeight.Medium : FontWeight.Regular)
        .padding({ top: 8, bottom: 8 });
      Row()
        .width('60%')
        .height(3)
        .backgroundColor(this.currentSubTab === index ? '#007AFF' : 'transparent')
        .borderRadius(1.5)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
    .onClick(() => {
      this.currentSubTab = index;
    })
  }

  // ══════════════════════════════════════════════════════════
  // 【Tab 1】明细页面
  // ══════════════════════════════════════════════════════════
  @Builder
  detailTabBuilder() {
    Column() {
      // 筛选栏
      Row() {
        Row() {
          Text(this.filterDateLabel)
            .fontSize(14)
            .fontColor('#333')
            .fontWeight(FontWeight.Medium);
          Text(' ▾')
            .fontSize(12)
            .fontColor('#999');
        }
        .padding({ top: 6, bottom: 6, left: 12, right: 12 })
        .backgroundColor(Color.White)
        .borderRadius(16)
        .shadow({ radius: 3, color: 'rgba(0,0,0,0.04)', offsetY: 2 })

        Row() {
          Text(this.filterTypeLabel)
            .fontSize(14)
            .fontColor('#333')
            .fontWeight(FontWeight.Medium);
          Text(' ▾')
            .fontSize(12)
            .fontColor('#999');
        }
        .padding({ top: 6, bottom: 6, left: 12, right: 12 })
        .backgroundColor(Color.White)
        .borderRadius(16)
        .shadow({ radius: 3, color: 'rgba(0,0,0,0.04)', offsetY: 2 })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ top: 12, bottom: 8, left: 16, right: 16 })

      Scroll() {
        Column() {
          this.summaryCardBuilder();
          this.billListBuilder();
        }
        .width('100%')
      }
      .scrollBar(BarState.Off)
      .layoutWeight(1)
      .edgeEffect(EdgeEffect.Spring)

      // 底部记一笔按钮
      Row() {
        Text('+  记一笔')
          .fontSize(16)
          .fontColor(Color.White)
          .fontWeight(FontWeight.Medium)
      }
      .width('100%')
      .height(48)
      .backgroundColor('#007AFF')
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
      .borderRadius({ topLeft: 24, topRight: 24 })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  summaryCardBuilder() {
    Row() {
      Column() {
        Text('支出')
          .fontSize(12)
          .fontColor('#999');
        Text(`¥${this.getSummary().totalExpense.toFixed(2)}`)
          .fontSize(22)
          .fontColor('#E74C3C')
          .fontWeight(FontWeight.Bold);
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Center)

      Column()
        .width(1)
        .height(40)
        .backgroundColor('#E8E8E8')

      Column() {
        Text('收入')
          .fontSize(12)
          .fontColor('#999');
        Text(`¥${this.getSummary().totalIncome.toFixed(2)}`)
          .fontSize(22)
          .fontColor('#27AE60')
          .fontWeight(FontWeight.Bold);
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Center)

      Column()
        .width(1)
        .height(40)
        .backgroundColor('#E8E8E8')

      Column() {
        Text('结余')
          .fontSize(12)
          .fontColor('#999');
        Text(this.getBalanceText())
          .fontSize(22)
          .fontColor(this.getBalanceColor())
          .fontWeight(FontWeight.Bold);
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .padding({ top: 16, bottom: 16 })
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({ radius: 8, color: 'rgba(0,0,0,0.04)', offsetY: 4 })
    .margin({ left: 16, right: 16, top: 4, bottom: 12 })
  }

  @Builder
  billListBuilder() {
    Column() {
      ForEach(this.sampleData, (group: DailyBillGroup) => {
        Column() {
          Row() {
            Text(group.label)
              .fontSize(15)
              .fontColor('#333')
              .fontWeight(FontWeight.Medium);
            Text(`  ${group.date}`)
              .fontSize(12)
              .fontColor('#999');
            Blank();
            if (group.totalExpense > 0) {
              Text(`支出 ¥${group.totalExpense.toFixed(2)}`)
                .fontSize(12)
                .fontColor('#E74C3C');
            }
            if (group.totalIncome > 0) {
              Text(`  收入 ¥${group.totalIncome.toFixed(2)}`)
                .fontSize(12)
                .fontColor('#27AE60');
            }
          }
          .width('100%')
          .padding({ top: 12, bottom: 6, left: 16, right: 16 });
        }

          Column() {
            ForEach(group.items, (item: BillItem) => {
              Row() {
                Text(item.categoryIcon)
                  .fontSize(28)
                Column() {
                  Text(item.category)
                    .fontSize(15)
                    .fontColor('#333');
                  Text(`${item.note}  ${item.date}`)
                    .fontSize(12)
                    .fontColor('#999');
                }
                .margin({ left: 10 })
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)

                Text(`${this.getItemPrefix(item.type)}¥${item.amount.toFixed(2)}`)
                  .fontSize(16)
                  .fontColor(this.getItemColor(item.type))
                  .fontWeight(FontWeight.Medium);
              }
            .width('100%')
            .padding({ top: 10, bottom: 10, left: 16, right: 16 })
            .backgroundColor(Color.White)
          });
          Column()
            .width('100%')
            .height(8)
            .backgroundColor('#F1F3F5')
        }
      });
    }
  }

  // ══════════════════════════════════════════════════════════
  // 【Tab 2】统计页面
  // ══════════════════════════════════════════════════════════
  @Builder
  statisticsTabBuilder() {
    Column() {
      Row() {
        Row() {
          Text(this.filterDateLabel)
            .fontSize(14)
            .fontColor('#333')
            .fontWeight(FontWeight.Medium);
          Text(' ▾')
            .fontSize(12)
            .fontColor('#999');
        }
        .padding({ top: 6, bottom: 6, left: 12, right: 12 })
        .backgroundColor(Color.White)
        .borderRadius(16)
        .shadow({ radius: 3, color: 'rgba(0,0,0,0.04)', offsetY: 2 })

        Row() {
          Text(this.statViewType === 0 ? '📈 报表' : '📅 日历')
            .fontSize(14)
            .fontColor('#333');
          Text(' ▾')
            .fontSize(12)
            .fontColor('#999');
        }
        .padding({ top: 6, bottom: 6, left: 12, right: 12 })
        .backgroundColor(Color.White)
        .borderRadius(16)
        .shadow({ radius: 3, color: 'rgba(0,0,0,0.04)', offsetY: 2 })
        .onClick(() => {
          this.statViewType = this.statViewType === 0 ? 1 : 0;
        });
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ top: 12, bottom: 8, left: 16, right: 16 })

      Scroll() {
        Column() {
          if (this.statViewType === 0) {
            this.chartSummaryBuilder();
          } else {
            this.calendarSummaryBuilder();
          }
        }
        .width('100%')
      }
      .scrollBar(BarState.Off)
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  chartSummaryBuilder() {
    Column() {
      // 总支出
      Column() {
        Text('总支出')
          .fontSize(13)
          .fontColor('#999');
        Text(`¥${this.getTotalExpenseNum().toFixed(2)}`)
          .fontSize(32)
          .fontColor('#333')
          .fontWeight(FontWeight.Bold);
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
      .padding({ top: 24, bottom: 20 })

      // 分类统计
      Column() {
        ForEach(this.getStatsList(), (cat: CategoryStat, index: number) => {
          Row() {
            Text(cat.icon)
              .fontSize(20);
            Text(cat.name)
              .fontSize(14)
              .fontColor('#333')
              .margin({ left: 8 })
              .layoutWeight(1);

            Row()
              .width('40%')
              .height(8)
              .backgroundColor('#F0F0F0')
              .borderRadius(4)

            Text(this.getStatPercentText(cat.ratio))
              .fontSize(12)
              .fontColor('#999')
              .width(40)
              .textAlign(TextAlign.End);

            Text(`¥${cat.amount.toFixed(2)}`)
              .fontSize(13)
              .fontColor('#333')
              .fontWeight(FontWeight.Medium)
              .width(80)
              .textAlign(TextAlign.End);
          }
          .width('100%')
          .padding({ top: 8, bottom: 8 })
          .alignItems(VerticalAlign.Center)
        });
      }
      .width('100%')
      .padding(16)
      .backgroundColor(Color.White)
      .borderRadius(12)
      .shadow({ radius: 8, color: 'rgba(0,0,0,0.04)', offsetY: 4 })

      // 收入分类
      if (this.getIncomeItems().length > 0) {
        Column() {
          Text('收入分类')
            .fontSize(16)
            .fontColor('#333')
            .fontWeight(FontWeight.Medium)
            .width('100%')
            .padding({ bottom: 12 });
          ForEach(this.getIncomeItems(), (item: IncomeItem) => {
            Row() {
              Text(item.icon).fontSize(20);
              Text(item.name).fontSize(14).fontColor('#333').margin({ left: 8 }).layoutWeight(1);
              Text(`+¥${item.amount.toFixed(2)}`)
                .fontSize(15)
                .fontColor('#27AE60')
                .fontWeight(FontWeight.Medium);
            }
            .width('100%')
            .padding({ top: 6, bottom: 6 });
          });
        }
        .width('100%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius(12)
        .shadow({ radius: 8, color: 'rgba(0,0,0,0.04)', offsetY: 4 })
        .margin({ top: 12 })
      }
    }
    .padding({ left: 16, right: 16 })
  }

  @Builder
  calendarSummaryBuilder() {
    Column() {
      Text('📅 日历视图')
        .fontSize(16)
        .fontColor('#333')
        .fontWeight(FontWeight.Medium)
        .margin({ top: 20, bottom: 12 });

      ForEach(this.sampleData, (group: DailyBillGroup) => {
        Row() {
          Text(group.date.slice(8))
            .fontSize(18)
            .fontColor('#333')
            .fontWeight(FontWeight.Bold)
            .width(24)
            .textAlign(TextAlign.Center);

          Column() {
            if (group.totalExpense > 0) {
              Text(`支出 ¥${group.totalExpense.toFixed(2)}`)
                .fontSize(13)
                .fontColor('#E74C3C');
            }
            if (group.totalIncome > 0) {
              Text(`收入 ¥${group.totalIncome.toFixed(2)}`)
                .fontSize(13)
                .fontColor('#27AE60');
            }
          }
          .margin({ left: 12 })
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .padding({ top: 10, bottom: 10, left: 16, right: 16 })
        .backgroundColor(Color.White)
        .borderRadius(8)
        .shadow({ radius: 4, color: 'rgba(0,0,0,0.03)', offsetY: 2 })
        .margin({ top: 6 })
      });
    }
    .padding({ left: 16, right: 16 })
  }

  getCategoryColor(index: number): ResourceColor {
    return COLOR_PALETTE[index % COLOR_PALETTE.length];
  }

  getItemPrefix(type: string): string {
    return type === 'expense' ? '-' : '+';
  }

  getItemColor(type: string): ResourceColor {
    return type === 'expense' ? '#E74C3C' : '#27AE60';
  }

  getStatPercentText(ratio: number): string {
    return `${(ratio * 100).toFixed(1)}%`;
  }
}
