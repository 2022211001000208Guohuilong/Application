import { AppStorageV2 } from '@kit.ArkUI'
import { TokenStorage } from '../stores/User'

@Entry
@ComponentV2
struct Index {
  // navPathStack: NavPathStack = new NavPathStack();
  navPathStack: NavPathStack = AppStorageV2.connect(NavPathStack, 'navPathStack', () => new NavPathStack())!
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  
  aboutToAppear(): void {
    // 检查用户是否已登录
    const isLoggedIn = this.tokenStorage.isLoggedIn()
    console.log('应用启动，登录状态:', isLoggedIn)
  }
  
  build() {
    Column() {
      Navigation(this.navPathStack) {
      }
      .onAppear(() => {
        // 检查用户是否已登录
        const isLoggedIn = this.tokenStorage.isLoggedIn()
        if (isLoggedIn) {
          // 已登录，直接跳转到主页面
          console.log('用户已登录，跳转到Layout页面')
          this.navPathStack.replacePathByName('Layout', null, false)
        } else {
          // 未登录，跳转到启动页
          console.log('用户未登录，跳转到Start页面')
          this.navPathStack.pushPathByName('Start', null, false)
        }
      })
      .hideNavBar(true)
    }
  }
}