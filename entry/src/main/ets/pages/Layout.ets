import { AddIdle } from "./tabsPage/AddIdle";
import { HomePage } from "./tabsPage/HomePage";
import { MessagePage } from "./tabsPage/MessagePage";
import { MinePage } from "./tabsPage/MinePage";
import { NearbyPage } from "./tabsPage/NearbyPage";
import { AppStorageV2, router } from "@kit.ArkUI";
import { TokenStorage } from "../stores/User";

@Builder
export function LayoutBuilder() {
  Layout()
}

interface TabClass {
  index: number
  text: string
  icon: Resource
}
@Entry
@ComponentV2
struct Layout {
  navPathStack: NavPathStack = new NavPathStack();
  @Local currentIndex: number = 0
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local refreshKey: number = 0
  @Local isShow: boolean = false

  aboutToAppear(): void {
    this.tokenStorage.currentTabIndex = 0
    this.currentIndex = 0
    this.tokenStorage.latestChat = {
      chat_id: 0,
      goods_id:0,
      from_user_id: 0,
      to_user_id: 0,
      chat_content: '',
      chat_type: 0,
      is_read: 0,
      create_time: ''
    }
  }

  // 格式化时间
  formatTime(timeString: string): number {
    const time = new Date(timeString);
    const now = new Date();
    const diff = now.getTime() - time.getTime();
    return diff / 1000
  }

  @Builder
  tabBuilder(tab: TabClass) {
    if (tab.index === 2) {
      Column({ space:5 }){
        Image(tab.icon)
          .width(45)
          .fillColor(this.currentIndex === tab.index? '#E858AA' : '#63AAAA')
        Text(tab.text)
          .fontSize(10)
          .fontColor(this.currentIndex === tab.index? '#E858AA' : '#63AAAA')
      }
    } else {
      Column({ space:5 }){
        Image(tab.icon)
          .width(this.currentIndex === tab.index? 26 : 24)
          .fillColor(this.currentIndex === tab.index? '#E858AA' : '#63AAAA')
        Text(tab.text)
          .fontSize(this.currentIndex === tab.index? 16 : 14)
          .fontColor(this.currentIndex === tab.index? '#E858AA' : '#63AAAA')
      }
      if (tab.index === 3 && this.tokenStorage.messageCount > 0) {
        Text(this.tokenStorage.messageCount > 99? '99+' : this.tokenStorage.messageCount.toString())
          .borderRadius('64lpx')
          .padding({top:'4lpx',bottom:'4lpx',left:'8lpx',right:'8lpx'})
          .fontColor('#fff')
          .fontSize('20lpx')
          .fontWeight(FontWeight.Bold)
          .position({x:'75lpx',y:'0lpx'})
          .backgroundColor('#fe4f4f')
          .textAlign(TextAlign.Center)
      }
    }
  }

  tabData: TabClass[] = [
    {index: 0, text: '首页', icon: $r('app.media.ic_home')},
    {index: 1, text: '附近', icon: $r('app.media.ic_location')},
    {index: 2, text: '', icon: $r('app.media.add_idle')},
    {index: 3, text: '消息', icon: $r('app.media.ic_message')},
    {index: 4, text: '我的', icon: $r('app.media.ic_mine')}
  ]
  build() {
    NavDestination() {
      if (this.tokenStorage.latestChat && this.formatTime(this.tokenStorage.latestChat.create_time) <= 6) {
        Row(){
          Row({ space: 16 }){
            Image(this.tokenStorage.form_user_avatar? this.tokenStorage.form_user_avatar : $r('app.media.avatar1'))
              .width(40)
              .borderRadius(8)
            Column({ space: 10 }) {
              Text(this.tokenStorage.form_user_name)
                .fontSize(15)
              Text(this.tokenStorage.latestChat.chat_type === 1? this.tokenStorage.latestChat.chat_content : '[图片]')
                .fontSize(12)
                .fontColor('#ff4c4c4c')
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis})
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Text('刚刚')
              .fontSize(13)
          }
          .width('96%')
          .height('100%')
          .zIndex(999)
          .backgroundColor('#e9f8f8f8')
          .borderRadius(20)
          .padding(16)
          .alignItems(VerticalAlign.Center)
          .onClick(async () => {
            router.pushUrl({
              url: 'pages/ChatPage',
              params: {
                chatUserId: this.tokenStorage.latestChat.from_user_id,
                goodsId: this.tokenStorage.latestChat.goods_id
              }
            });
          })
        }
        .width('100%')
        .height(80)
        .position({x:0, y: 0})
        .zIndex(999)
        .backgroundColor('#00ffffff')
        .borderRadius(20)
        .justifyContent(FlexAlign.Center)
      }
      Tabs({
        barPosition: BarPosition.End,
        index: this.currentIndex,
      }){
        ForEach(this.tabData, (item:TabClass, index: number) => {
          TabContent(){
            if (item.index === 0) {
              HomePage()
            } else if(item.index === 1) {
              NearbyPage()
            } else if(item.index === 2) {
              AddIdle()
            } else if(item.index === 3) {
              MessagePage()
            } else if(item.index === 4) {
              MinePage()
            }
          }
          .tabBar(this.tabBuilder(item))
          .backgroundColor('#131215')
          .shadow({
            radius: 12,
            color: '#20000000',  // 更透明的阴影
            offsetY: -2
          })
        })
      }
      .scrollable(false)
      .backgroundColor($r('app.color.default_background'))
      .onChange((index: number) =>{
        this.tokenStorage.currentTabIndex = index
        this.currentIndex = index
      })
    }
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .backgroundColor(this.tokenStorage.currentTabIndex === 0? '#ffe9e774' : '#fff')
    .onReady((ctx: NavDestinationContext) => {
      // NavDestinationContext获取当前所在的导航控制器
      this.navPathStack = ctx.pathStack;
    })
  }
}