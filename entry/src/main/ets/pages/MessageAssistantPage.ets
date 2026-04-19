// 消息助手页面 - 展示系统消息和交易消息
import { SystemNotice, Message, AssistantMessage as GlobalAssistantMessage} from '../models/global';
import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { getMessages, markMessageAsRead } from '../services/ApiService';
import { TokenStorage } from '../stores/User';

// 使用全局定义的接口
export type AssistantMessage = GlobalAssistantMessage;
interface AssistantMessageResult{
  code:number,
  message: string,
  data?: AssistantMessage[]
}
@Entry
@ComponentV2
export struct MessageAssistantPage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local messageList: AssistantMessage[] = [];
  @Local activeTab: 0 | 1 = 0;
  @Local isLoading: boolean = false;
  @Local isRefreshing: boolean = false

  async aboutToAppear(): Promise<void> {
    await this.loadMessages();
  }

  // 异步加载数据
  async loadMessages() {
    this.isLoading = true;
    try {
      const params = router.getParams() as Record<string, string>;
      if (params) {
        // 方式1：直接传递goods对象（JSON字符串）
        if (params['messageList']) {
          try {
            this.messageList = JSON.parse(params['messageList']);
          } catch (e) {
            console.error('解析商品数据失败:', e);
          }
        }
      }
    } catch (error) {
      console.error('加载数据失败:', error);
    } finally {
      this.isLoading = false;
    }
  }

  //获取消息
  async loadMessageList() {
    const res: AssistantMessageResult = await getMessages(this.tokenStorage.userId);
    if (res.code === 200) {
      this.messageList = res.data || []
    } else {
      prompt.showToast({message: res.message})
    }
  }

  // async loadMessages(): Promise<void> {
  //   this.isLoading = true;
  //
  //   try {
  //     // 模拟加载消息助手数据
  //     await new Promise<void>(resolve => setTimeout(resolve, 1000));
  //
  //     const mockMessages: AssistantMessage[] = [
  //       {
  //         id: '1',
  //         type: 'system',
  //         title: '系统通知',
  //         content: '您的账号已成功注册，欢迎使用邻里交换平台！',
  //         time: new Date(Date.now() - 1000 * 60 * 30).toISOString(),
  //         isRead: true
  //       } as AssistantMessage,
  //       {
  //         id: '2',
  //         type: 'trade',
  //         title: '交易提醒',
  //         content: '您发布的"二手自行车"有新的交易请求，请及时处理',
  //         time: new Date(Date.now() - 1000 * 60 * 15).toISOString(),
  //         isRead: false,
  //         extraData: { goodsId: 123 } as ExtraData
  //       } as AssistantMessage,
  //       {
  //         id: '3',
  //         type: 'system',
  //         title: '平台更新',
  //         content: '新版本已发布，修复了若干问题，请及时更新',
  //         time: new Date(Date.now() - 1000 * 60 * 60 * 2).toISOString(),
  //         isRead: true
  //       } as AssistantMessage,
  //       {
  //         id: '4',
  //         type: 'trade',
  //         title: '交易完成',
  //         content: '您与用户"小明"的交易已完成，请及时确认收货',
  //         time: new Date(Date.now() - 1000 * 60 * 60 * 5).toISOString(),
  //         isRead: true,
  //         extraData: { sessionId: 'abc123' } as ExtraData
  //       } as AssistantMessage
  //     ];
  //
  //     this.messageList = mockMessages;
  //   } catch (error) {
  //     console.error('加载消息助手数据失败:', error);
  //   } finally {
  //     this.isLoading = false;
  //   }
  // }

  // 处理消息点击
  async handleMessageClick(message: AssistantMessage): Promise<void> {
    this.messageList[this.messageList.findIndex((item) => item.msg_id === message.msg_id)].is_read = 1
    // console.log('111', this.messageList[0].msg_content, this.messageList[0].is_read,)
    await markMessageAsRead(message.msg_id, this.tokenStorage.userId)
    await this.loadMessageList()
    // 根据消息类型处理不同的跳转逻辑
    // if (message.msg_type !== 1) {
    //   // 跳转到对应的聊天会话
    //   router.pushUrl({
    //     url: 'pages/ChatPage',
    //     params: {
    //       userId: this.userId
    //     }
    //   });
    // }
  }

  @Builder
  buildHeader() {
    Row() {
      Text('消息助手')
        .fontSize(18)
        .fontColor('#333333')
        .fontWeight(FontWeight.Bold)
        .alignSelf(ItemAlign.Start)
        .margin({ left: 16, top: 12, bottom: 12 })

      Image($r('app.media.back'))
        .width(20)
        .position({x:10, y: 10})
        .onClick(() => {
          router.back()
        })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  buildTabBar() {
    Row({ space: 0 }) {
      this.buildTabItem('全部', 0)
      this.buildTabItem('未读', 1)
    }
    .width('100%')
    .backgroundColor(Color.White)
    .border({ width: 1, color: '#E5E5E5', style: BorderStyle.Solid })
  }

  @Builder
  buildTabItem(title: string, tab: 0 | 1) {
    Button(title)
      .fontSize(14)
      .fontColor(this.activeTab === tab ? '#007AFF' : '#666666')
      .backgroundColor(Color.Transparent)
      .layoutWeight(1)
      .height(44)
      .border({
        width: this.activeTab === tab ? 2 : 0,
        color: '#007AFF',
        style: BorderStyle.Solid
      })
      .onClick(() => {
        this.activeTab = tab;
      })
  }

  @Builder
  buildMessageList() {
    Refresh({ refreshing: $$this.isRefreshing }) {
      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
          Text('加载中...')
            .fontSize(14)
            .fontColor('#666666')
            .margin({ top: 12 })
        }
        .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else if (this.messageList.length === 0) {
        Column() {
          Image($r('app.media.ic_message'))
            .width(120)
            .height(120)
            .fillColor('#CCCCCC')
          Text('暂无消息')
            .fontSize(16)
            .fontColor('#999999')
            .margin({ top: 16 })
          Text('暂时没有新的消息')
            .fontSize(14)
            .fontColor('#CCCCCC')
            .margin({ top: 8 })
        }
        .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        List({ space: 0 }) {
          ForEach(this.messageList, (message: AssistantMessage) => {
            if (this.activeTab === 0 || (this.activeTab === 1 && message.is_read === 0)) {
              ListItem() {
                this.buildMessageItem(message)
              }
            }
          })
        }
        .width('100%')
        .listDirection(Axis.Vertical)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
      }
    }
    .onStateChange((refreshStatus: RefreshStatus) => {
      // console.info('Refresh onStatueChange state is ' + refreshStatus);
    })
    .onOffsetChange((value: number) => {
      // console.info('Refresh onOffsetChange offset:' + value);
    })
    .onRefreshing(async () => {
      await this.loadMessageList()
      setTimeout(() => {
        this.isRefreshing = false;
      }, 500)
    })
    .refreshOffset(64)
    .pullToRefresh(true)
    .layoutWeight(1)
  }

  @Builder
  buildMessageItem(message: AssistantMessage) {
    Row({ space: 12 }) {
      // 消息图标
      Column() {
        Image(this.getMessageIcon(message.msg_type))
          .width(24)
          .height(24)
          .fillColor(this.getMessageIconColor(message.msg_type))

        // 未读标记
        if (message.is_read === 0) {
          Blank()
            .width(8)
            .height(8)
            .backgroundColor('#FF3B30')
            .borderRadius(4)
            .margin({ top: 4 })
        }
      }
      .alignItems(HorizontalAlign.Center)

      // 消息内容
      Column({ space: 4 }) {
        Row() {
          Text(message.msg_content)
            .fontSize(12)
            .fontColor(message.is_read ? '#666666' : '#333333')
            .fontWeight(message.is_read ? FontWeight.Normal : FontWeight.Medium)
            .layoutWeight(1)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Text(this.formatTime(message.create_time))
            .fontSize(12)
            .fontColor('#999999')
        }
        .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height(60)
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(Color.White)
    .border({width: {bottom: 1}, color:'#ddd'})
    .onClick(async () => {
      if (message.is_read === 0) {
        this.handleMessageClick(message);
      }
    })
  }

  // 获取消息图标
  getMessageIcon(index: number): Resource {
    switch (index) {
      case 1:
        return $r('app.media.system');
      case 2:
        return $r('app.media.transaction');
      default:
        return $r('app.media.logistics');
    }
  }

  // 获取消息图标颜色
  getMessageIconColor(type: number): string {
    switch (type) {
      case 1:
        return '#007AFF';
      case 2:
        return '#fffffc13';
      default:
        return '#ff49ff00';
    }
  }

  // 格式化时间
  formatTime(timeString: string): string {
    const time = new Date(timeString);
    const now = new Date();
    const diff = now.getTime() - time.getTime();

    const days = Math.floor(diff / (1000 * 60 * 60 * 24));
    const hours = Math.floor(diff / (1000 * 60 * 60));
    const minutes = Math.floor(diff / (1000 * 60));

    if (days > 0) {
      return `${days}天前`;
    } else if (hours > 0) {
      return `${hours}小时前`;
    } else if (minutes > 0) {
      return `${minutes}分钟前`;
    } else {
      return '刚刚';
    }
  }

  build() {
    Column() {
      // 头部
      this.buildHeader()

      // 标签栏
      this.buildTabBar()

      // 消息列表
      this.buildMessageList()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}