import { AssistantMessage, ChatSession, Message, UserInfo } from '../../models/global';
import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { getMessages, getChatList, getUserInfo, markAllAsRead } from '../../services/ApiService';
import { TokenStorage } from '../../stores/User';

interface MessageResult{
  code:number,
  message: string,
  data?: Message[]
}
interface AssistantMessageResult{
  code:number,
  message: string,
  data?: AssistantMessage[]
}
interface User{
  code:number,
  message: string,
  data?: UserInfo
}
interface UserUnread {
  userId: number,
  count: number
}
@Entry
@ComponentV2
export struct MessagePage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local chatSessions: ChatSession[] = [];
  @Local activeTab: 0 | 1 = 0;
  @Local isLoading: boolean = false;
  @Local isRefreshing: boolean = false
  @Local selectedSession: ChatSession | null = null;
  @Local messageList: AssistantMessage[] = []
  @Local chatList: Message[] = []
  @Local chatUserIdList: number[] = []
  @Local chatUserInfoList: UserInfo[] = []
  @Local userUnreadList: UserUnread[] = []
  @Local UnreadChatList: UserUnread[] = []
  @Local unreadList: Message[] = []
  @Local isShow: boolean = false

  async aboutToAppear(): Promise<void> {
    if (this.tokenStorage.token) {
      await this.loadMessageList()
      await this.loadChatList()
      this.stopInterval()
      this.startInterval()
    }
  }

  aboutToDisappear(): void {
    this.stopInterval()
  }

  onPageHide(): void {
    this.stopInterval()
  }

  // 监听 token 变化
  @Monitor('tokenStorage.token')
  async onTokenChange(): Promise<void> {
    this.chatList = []
    this.chatUserIdList = []
    this.chatUserInfoList = []
    this.unreadList = []
    this.userUnreadList = []
    this.messageList = []
    this.stopInterval()
    if (this.tokenStorage.token) {
      // await this.loadMessageList()
      // await this.loadChatList()
      // this.stopInterval()
      this.startInterval()
    }
  }

  // 监听变化
  // @Monitor('tokenStorage.isMessageDataChange')
  // async onChatChange(): Promise<void> {
  //   if (this.tokenStorage.isMessageDataChange) {
  //     // await this.loadMessageList()
  //     // await this.loadChatList()
  //     this.stopInterval()
  //     // this.startInterval()
  //     this.tokenStorage.isMessageDataChange = false
  //   }
  // }

  private intervalId: number = 0;

  // 启动定时任务
  startInterval() {
    this.intervalId = setInterval(async () => {
      await this.loadMessageList()
      await this.loadChatList()
    }, 2000);
  }

  // 停止定时任务
  stopInterval() {
    if (this.intervalId !== 0) {
      clearInterval(this.intervalId);
      this.intervalId = 0;
    }
  }


  //获取消息
  async loadMessageList() {
    const res: AssistantMessageResult = await getMessages(this.tokenStorage.userInfo.user_id);
    // console.log('数据111', JSON.stringify(res))
    if (res.code === 200) {
      this.messageList = res.data || []
    } else {
      prompt.showToast({message: res.message})
    }
  }

  //获取对话消息
  async loadChatList() {
    const res: MessageResult = await getChatList(this.tokenStorage.userInfo.user_id);
    this.chatList = []
    this.chatUserIdList = []
    this.unreadList = []
    this.userUnreadList = []
    if (res.code === 200) {
      this.chatList = res.data || []
      this.tokenStorage.messageCount = this.chatList.filter((item) => item.to_user_id === this.tokenStorage.userId && item.is_read === 0).length
      // console.log('chatUserIdList数据1', JSON.stringify(this.chatList))
      this.chatUserIdList = this.chatList.reduce((acc: number[], item) => {
        // 判断是否需要添加对方用户ID
        if (item.from_user_id === this.tokenStorage.userInfo.user_id &&
          !acc.includes(item.to_user_id)) {
          acc.push(item.to_user_id);
        } else if (item.to_user_id === this.tokenStorage.userInfo.user_id &&
          !acc.includes(item.from_user_id)) {
          acc.push(item.from_user_id);
        }
        return acc;
      }, []);

      // 串行获取，按顺序执行（内存占用小）
      const userInfoList: UserInfo[] = [];
      for (const userId of this.chatUserIdList) {
        try {
          const userInfoRes: User = await getUserInfo(userId);
          if (userInfoRes.data) {
            userInfoList.push(userInfoRes.data);
          }
        } catch (error) {
          console.error(`获取用户 ${userId} 信息失败:`, error);
          // 继续处理下一个
        }
      }
      this.chatUserInfoList = []
      this.chatUserInfoList = userInfoList;

      this.unreadList = this.chatList.filter((item) => item.to_user_id === this.tokenStorage.userInfo.user_id && item.is_read === 0)
      this.tokenStorage.latestChat = this.unreadList[0]
      this.tokenStorage.form_user_avatar = this.chatUserInfoList.find(item => item.user_id === this.tokenStorage.latestChat.from_user_id)?.user_avatar || ''
      this.tokenStorage.form_user_name = this.chatUserInfoList.find(item => item.user_id === this.tokenStorage.latestChat.from_user_id)?.user_nickname || ''
      for (const item of this.unreadList) {
        if (this.userUnreadList.find((a) => a.userId === item.from_user_id)) {
          this.userUnreadList.find((a) => a.userId === item.from_user_id)!.count++
        } else {
          this.userUnreadList.push({
            userId: item.from_user_id,
            count: 1
          })
        }
      }
      this.UnreadChatList = []
      this.UnreadChatList = this.userUnreadList
      // console.log('chatUserIdList数据3', JSON.stringify(this.userUnreadList))
    } else {
      prompt.showToast({message: res.message})
    }
  }

  // 更新交易状态
  async updateTradeStatus(sessionId: string, status: 'pending' | 'confirmed' | 'completed' | 'cancelled'): Promise<void> {
    try {
      // 模拟API调用
      await new Promise<void>(resolve => setTimeout(resolve, 500));

      // 更新本地状态
      const sessionIndex = this.chatSessions.findIndex(s => s.session_id === sessionId);
      if (sessionIndex !== -1) {
        this.chatSessions[sessionIndex].trade_status = status;
        this.chatSessions = [...this.chatSessions];
      }

      this.showToast('交易状态已更新');
    } catch (error) {
      console.error('更新交易状态失败:', error);
      this.showToast('操作失败，请重试');
    }
  }

  // 显示提示
  showToast(message: string): void {
    console.log('Toast:', message);
  }

  async markAllAsRead(): Promise<void>{
    this.userUnreadList = []
    this.messageList = []
    await markAllAsRead(this.tokenStorage.userId)
  }

  @Builder
  buildHeader() {
    Row() {
      Row() {
        Text('消息')
          .fontSize(18)
          .fontColor('#333333')
          .fontWeight(FontWeight.Bold)
          .alignSelf(ItemAlign.Start)
        if (this.chatList.filter((item) => item.to_user_id === this.tokenStorage.userId && item.is_read === 0).length > 0)
        Text(`(${this.tokenStorage.messageCount})`)
          .fontSize(13)
          .fontColor('#333333')
          .fontWeight(FontWeight.Bold)
          .alignSelf(ItemAlign.Start)
      }.alignItems(VerticalAlign.Center)

      Blank()
      Button() {
        Row() {
          Image($r('app.media.clean'))
            .width(14)
          Text('全部已读')
            .fontSize(12)
            .fontColor('#707070')
        }
      }
      .backgroundColor('#ddd')
      .padding({left: 5, right: 5, top: 2, bottom: 2})
      .border({radius: 5})
      .onClick(async () => {
        if (this.tokenStorage.token) {
          await this.markAllAsRead()
          this.tokenStorage.messageCount = 0
        }
      })
    }
    .width('100%')
    .backgroundColor(Color.White)
    .padding({left: 12, top: 12, bottom: 12, right: 12})
    // .justifyContent(FlexAlign.SpaceBetween)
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
      } else if (!this.isLoading && this.messageList.length === 0 && this.chatList.length === 0) {
        Column() {
          Image($r('app.media.ic_message'))
            .width(120)
            .height(120)
            .fillColor('#CCCCCC')
          Text('暂无消息')
            .fontSize(16)
            .fontColor('#999999')
            .margin({ top: 16 })
          if (this.tokenStorage.token === '') {
            Row() {
              Text('未登录？')
                .fontSize(14)
                .fontColor('#CCCCCC')
              Text('前往登录')
                .fontSize(14)
                .fontColor('#ff1c9dff')
                .onClick(() => {
                  router.pushUrl({
                    url:'pages/Login'
                  })
                })
            }
            .margin({ top: 8 })
          } else {
            Text('快去和卖家聊聊吧')
              .fontSize(14)
              .fontColor('#CCCCCC')
              .margin({ top: 8 })
          }
        }
        .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        List({ space: 0 }) {
          // 消息助手项
          if ((this.activeTab === 0 && this.messageList.length > 0) || (this.activeTab === 1 && this.messageList.find(item => item.is_read === 0))) {
            ListItem() {
              this.buildMessageAssistantItem()
            }
          }

          // 用户消息列表
          ForEach(this.chatUserIdList, (id: number, index: number) => {
            if (this.activeTab === 0 || (this.activeTab === 1 && this.userUnreadList.find((item) => item.userId === id))) {
              ListItem() {
                this.buildMessageItem(id, index)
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
    .onRefreshing(async () => {
      await this.loadMessageList()
      await this.loadChatList()
      this.isRefreshing = false;
      // setTimeout(() => {
      //   this.isRefreshing = false;
      // }, 500)
    })
    .refreshOffset(64)
    .pullToRefresh(true)
    .layoutWeight(1)
  }

  @Builder
  buildMessageAssistantItem() {
    Row({ space: 12 }) {
      // 消息助手图标
      Column() {
        Image($r('app.media.message_assistant'))
          .width(48)
          .height(48)
          .fillColor('#007AFF')
          .borderRadius(24)

        // 未读标记（如果有系统消息或交易消息）
        if (this.messageList.find(item => item.is_read === 0)) {
          Blank()
            .width(12)
            .height(12)
            .backgroundColor('#FF3B30')
            .borderRadius(6)
            .position({ x: 36, y: 0 })
        }
      }

      // 消息助手内容
      Column({ space: 4 }) {
        Row() {
          Text('消息助手')
            .fontSize(16)
            .fontColor('#333333')
            .fontWeight(FontWeight.Medium)
            .layoutWeight(1)

          Text(this.formatTime(this.messageList[0]?.create_time))
            .fontSize(12)
            .fontColor('#999999')
        }
        .width('100%')

        Text('查看系统消息和交易提醒')
          .fontSize(14)
          .fontColor('#666666')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(Color.White)
    .border({ width: { bottom: 1 }, color: '#E5E5E5', style: BorderStyle.Solid })
    .onClick(() => {
      router.pushUrl({
        url: 'pages/MessageAssistantPage',
        params: {
          messageList: JSON.stringify(this.messageList) as string,
        }
      });
    })
  }

  @Builder
  buildMessageItem(id: number, index: number) {
    Row({ space: 12 }) {
      // 头像
      Image(this.chatUserInfoList && this.chatUserInfoList[index]?.user_avatar
        ? this.chatUserInfoList[index].user_avatar : $r('app.media.avatar2'))
        .width(48)
        .height(48)
        .borderRadius(24)
        .objectFit(ImageFit.Cover)

      // 消息内容
      Column({ space: 4 }) {
        Row() {
          Text(this.chatUserInfoList && this.chatUserInfoList[index]
            ? this.chatUserInfoList[index].user_nickname
            : '加载中...')
            .fontSize(16)
            .fontColor('#333333')
            .fontWeight(FontWeight.Medium)
            .layoutWeight(1)
          //时间
          Text(this.formatTime(this.chatList.find((item) => item.from_user_id === id || item.to_user_id === id)!.create_time))
            .fontSize(12)
            .fontColor('#999999')
        }
        .width('100%')

        //内容
        Row() {
          Text(this.chatList.find((item) => item.from_user_id === id || item.to_user_id === id)!.chat_type === 1? this.chatList.find((item) => item.from_user_id === id || item.to_user_id === id)!.chat_content : '[图片]')
            .fontSize(14)
            .fontColor('#666666')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)

          // 未读消息数
          if (this.UnreadChatList.find((item) => item.userId === id)) {
            Text(this.UnreadChatList.find((item) => item.userId === id)!.count.toString())
              .fontSize(10)
              .fontColor(Color.White)
              .backgroundColor('#FF3B30')
              .borderRadius(10)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .textAlign(TextAlign.Center)
          }
        }
        .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(Color.White)
    .border({ width: { bottom: 1 }, color: '#E5E5E5', style: BorderStyle.Solid })
    .hoverEffect(HoverEffect.Highlight)
    .onClick(async () => {
      // if (this.userUnreadList.find((item) => item.userId === id)) {
      //   this.userUnreadList.splice(this.userUnreadList.findIndex((item) => item.userId === id), 1)
      // }
      router.pushUrl({
        url: 'pages/ChatPage',
        params: {
          chatUserId: this.chatUserInfoList[index].user_id,
          goodsId: this.chatList.find((item) => item.from_user_id === id || item.to_user_id === id)!.goods_id
        }
      });
    })
  }

  @Builder
  buildTradeActions(session: ChatSession) {
    if (this.selectedSession?.session_id === session.session_id) {
      Column() {
        // 遮罩层
        Blank()
          .backgroundColor('#00000060')
          .onClick(() => {
            this.selectedSession = null;
          })

        // 操作面板
        Column({ space: 8 }) {
          Text('交易操作')
            .fontSize(16)
            .fontColor('#333333')
            .fontWeight(FontWeight.Bold)

          if (session.trade_status === 'pending') {
            Button('确认交易')
              .fontSize(14)
              .fontColor(Color.White)
              .backgroundColor('#007AFF')
              .borderRadius(6)
              .width('100%')
              .height(36)
              .onClick(() => {
                this.updateTradeStatus(session.session_id, 'confirmed');
                this.selectedSession = null;
              })

            Button('取消交易')
              .fontSize(14)
              .fontColor('#666666')
              .backgroundColor('#F5F5F5')
              .borderRadius(6)
              .width('100%')
              .height(36)
              .onClick(() => {
                this.updateTradeStatus(session.session_id, 'cancelled');
                this.selectedSession = null;
              })
          } else if (session.trade_status === 'confirmed') {
            Button('交易完成')
              .fontSize(14)
              .fontColor(Color.White)
              .backgroundColor('#34C759')
              .borderRadius(6)
              .width('100%')
              .height(36)
              .onClick(() => {
                this.updateTradeStatus(session.session_id, 'completed');
                this.selectedSession = null;
              })
          }

          Button('取消')
            .fontSize(14)
            .fontColor('#666666')
            .backgroundColor('#F5F5F5')
            .borderRadius(6)
            .width('100%')
            .height(36)
            .onClick(() => {
              this.selectedSession = null;
            })
        }
        .width('80%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius(12)
        .alignSelf(ItemAlign.Center)
      }
      .width('100%')
      .height('100%')
      .position({ x: 0, y: 0 })
      .justifyContent(FlexAlign.Center)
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

  // 获取交易状态文本
  getTradeStatusText(status: string): string {
    switch (status) {
      case 'pending': return '待确认';
      case 'confirmed': return '已确认';
      case 'completed': return '已完成';
      case 'cancelled': return '已取消';
      default: return '正常';
    }
  }

  // 获取交易状态颜色
  getTradeStatusColor(status: string): string {
    switch (status) {
      case 'pending': return '#FF9500';
      case 'confirmed': return '#007AFF';
      case 'completed': return '#34C759';
      case 'cancelled': return '#FF3B30';
      default: return '#666666';
    }
  }

  // 获取交易状态背景色
  getTradeStatusBgColor(status: string): string {
    switch (status) {
      case 'pending': return '#FFF5E6';
      case 'confirmed': return '#E6F3FF';
      case 'completed': return '#E6F7EB';
      case 'cancelled': return '#FFE6E6';
      default: return '#F5F5F5';
    }
  }

  build() {
    Stack() {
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

      // 交易操作面板
      if (this.selectedSession) {
        this.buildTradeActions(this.selectedSession)
      }
    }
    .width('100%')
    .height('100%')
  }
}