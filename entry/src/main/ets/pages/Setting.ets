import { AppStorageV2, prompt, router } from "@kit.ArkUI"
import { TokenStorage } from "../stores/User";
import { changePassword } from '../services/ApiService';
import { networkPreferences } from '../stores/UserPreferences';
import { setApiEndpoint } from '../utils/Request';

@Entry
@ComponentV2
export struct SettingPage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local apiHost: string = networkPreferences.apiHost
  @Local apiPort: string = `${networkPreferences.apiPort}`

  // 退出登录
  async logout(): Promise < void> {
    // 使用新的clearToken方法，同时清理持久化存储
    this.tokenStorage.clearToken();
    // 使用replaceUrl替换当前页面，避免返回设置页面
    router.replaceUrl({
      url: 'pages/Login'
    })
  }

  @Builder
  buildSettingItem(title: string, subtitle: string, type: string, onClick ?: () => void) {
    Row() {
      Column({ space: 2 }) {
        Text(title)
          .fontSize(16)
          .fontColor('#333333')

        Text(subtitle)
          .fontSize(12)
          .fontColor('#666666')
      }
      .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

      Image($r('app.media.enter'))
        .width(16)
        .height(16)
        .fillColor('#999999')
    }
    .width('100%')
      .height(60)
      .backgroundColor('#fff')
      .padding({ left: 20, right: 20 })
      .border({
        width: { bottom: 1 },
        color: '#F5F5F5'
      })
      .onClick(() => {
        if (onClick) {
          onClick();
        }
      })
  }

  build() {
    Column() {
      Row() {
        Text('设置')
          .fontSize(18)
          .fontColor('#333333')
          .fontWeight(FontWeight.Bold)
          .textAlign(TextAlign.Center)

        Image($r('app.media.back'))
          .width(20)
          .position({ x: 10, y: 15 })
          .onClick(() => {
            // this.showSettings = false
            router.back()
          })
      }
      .width('100%')
        .height(50)
        .justifyContent(FlexAlign.Center)
        .border({
          width: { bottom: 1 },
          color: '#F5F5F5'
        })

      Column() {
        Scroll() {
          Column() {
            Column({ space: 12 }) {
              Text('服务配置')
                .fontSize(14)
                .fontColor('#333333')
                .fontWeight(FontWeight.Medium)
                .width('100%')

              Row({ space: 12 }) {
                TextInput({ placeholder: '服务器IP/域名', text: this.apiHost })
                  .layoutWeight(1)
                  .height(40)
                  .borderRadius(8)
                  .backgroundColor('#F5F5F5')
                  .padding({ left: 12, right: 12 })
                  .onChange((value: string) => {
                    this.apiHost = value
                  })

                TextInput({ placeholder: '端口', text: this.apiPort })
                  .width(90)
                  .height(40)
                  .borderRadius(8)
                  .backgroundColor('#F5F5F5')
                  .padding({ left: 12, right: 12 })
                  .type(InputType.Number)
                  .onChange((value: string) => {
                    this.apiPort = value
                  })
              }
              .width('100%')

              Button('保存服务地址')
                .fontSize(14)
                .fontColor(Color.White)
                .backgroundColor('#007AFF')
                .borderRadius(8)
                .height(40)
                .width('100%')
                .onClick(() => {
                  const port = parseInt(this.apiPort, 10)
                  if (!this.apiHost.trim() || Number.isNaN(port) || port <= 0) {
                    prompt.showToast({ message: '请输入正确的服务器地址和端口', duration: 1500 })
                    return
                  }
                  setApiEndpoint(this.apiHost.trim(), port)
                  prompt.showToast({ message: '已保存', duration: 1000 })
                })
            }
            .padding({ left: 20, right: 20, top: 16, bottom: 16 })
              .backgroundColor('#fff')

            this.buildSettingItem('个人信息', '编辑个人资料', 'profile', () => {
              if (this.tokenStorage.token) {
                router.pushUrl({
                  url: 'pages/UserProfilePage'
                });
              } else {
                router.pushUrl({
                  url: 'pages/Login'
                })
              }
            })
            this.buildSettingItem('收货地址', '管理收货地址', 'address', () => {
              router.pushUrl({
                url: 'pages/AddressListPage'
              });
              // this.showSettings = false;
            })
            this.buildSettingItem('账号安全', '修改密码', 'security', () => {
              if (this.tokenStorage.token) {
                router.pushUrl({
                  url: 'pages/ChangePasswordPage'
                });
              } else {
                router.pushUrl({
                  url: 'pages/Login'
                })
              }
            })
            this.buildSettingItem('消息通知', '推送设置', 'notification')
            this.buildSettingItem('隐私设置', '隐私保护', 'privacy')
            this.buildSettingItem('关于我们', '版本信息', 'about')

            // 退出登录
            Button('退出登录')
              .fontSize(16)
              .fontColor('#FF3B30')
              .backgroundColor(Color.Transparent)
              .width('100%')
              .height(44)
              .onClick(() => {
                if (this.tokenStorage.token) {
                  this.tokenStorage.isMessageDataChange = true
                  this.logout();
                }
                // this.showSettings = false;
              })
          }
        }
        .scrollBar(BarState.Off)
      }
      .layoutWeight(1)
    }
    .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#fff')
    // .backgroundColor(Color.White)
  }
}
