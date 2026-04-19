import { AppStorageV2, prompt, router } from '@kit.ArkUI'
import { draftData } from '../models/DraftData';
import { UserInfo } from '../models/global';
import { login } from '../services/ApiService';
import { TokenStorage } from '../stores/User'
// 定义登录响应类型
export interface LoginResponse {
  code: number;
  message: string;
  data: Data
}
export interface Data {
  user: UserInfo,
  token: string;  // 服务器返回的 JWT token
}
@Builder
export function StartBuilder() {
  Start()
}

@ComponentV2
struct Start {
  navPathStack: NavPathStack = new NavPathStack();
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!

  @Local timeout: number = 1; // 初始倒计时3秒
  timer: number | null = null; // 定义定时器变量，用于后续清理
  @Local userName: string = ''
  @Local password: string = ''
  aboutToAppear(): void {
    this.loadDraft()
    this.timer = setInterval(() => {
      this.timeout = this.timeout - 0.5; // 每过去1秒，timeout减1
      // 倒计时结束（timeout≤0）时执行操作
      if (this.timeout <= 0) {
        clearInterval(this.timer!); // 清理定时器，防止内存泄漏
        this.timer = null; // 重置定时器变量
        // 执行原业务的路由跳转逻辑
        this.navPathStack.replacePathByName('Layout', null, false);
      }
    }, 1000); // 定时器间隔：1000毫秒（1秒）
  }

  // 可选：页面销毁时清理定时器（避免定时器残留）
  aboutToDisappear(): void {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
  }

  // 加载草稿功能
  loadDraft(): void {
    try {
      // 检查是否有草稿数据
      if (draftData.user_account.trim() !== '' && draftData.user_pwd !== '') {
        this.userName = draftData.user_account;
        this.password = draftData.user_pwd;
        this.Login()
      } else {
        console.log('没有检测到草稿数据');
      }
    } catch (error) {
      console.error('加载草稿失败:', error);
    }
  }

  //获取用户接口.
  private async Login() {
    const res: LoginResponse = await login(this.userName, this.password)
    if (res.code === 200) {
      if (res.data.token && res.data) {
        // 显示成功消息
        prompt.showToast({
          message: '已登录',
          duration: 2000
        });
      } else {
        prompt.showToast({
          message: '登录失败：响应数据不完整',
          duration: 2000
        });
      }
    } else {
      prompt.showToast({
        message: res.message || '登录失败',
        duration: 2000
      });
    }
    // try {
    //   const res: LoginResponse = await login(this.userName, this.password)
    //   if (res.code === 200) {
    //     if (res.data.token && res.data) {
    //       // 显示成功消息
    //       prompt.showToast({
    //         message: '已登录',
    //         duration: 2000
    //       });
    //     } else {
    //       prompt.showToast({
    //         message: '登录失败：响应数据不完整',
    //         duration: 2000
    //       });
    //     }
    //   } else {
    //     prompt.showToast({
    //       message: res.message || '登录失败',
    //       duration: 2000
    //     });
    //   }
    // } catch (error) {
    //   console.error('登录请求失败:', error);
    //   prompt.showToast({
    //     message: '网络请求失败，请检查网络连接',
    //     duration: 2000
    //   });
    // }
  }

  build() {
    NavDestination() {
      //内容堆叠
      Stack({ alignContent: Alignment.TopEnd }) {
        Image($r('app.media.ad'))
          .width('100%')
          .height('100%')
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        // Button(`${this.timeout} 跳过`).onClick(() => {
        //   this.navPathStack.replacePathByName('Layout', null, false)
        //   if (this.timer) {
        //     clearInterval(this.timer);
        //     this.timer = null;
        //   }
        // })
        //   .backgroundColor(Color.Gray)
        //   .margin({ right: 15 })
      }
    }
    .onReady((ctx: NavDestinationContext) => {
      // NavDestinationContext获取当前所在的导航控制器
      this.navPathStack = ctx.pathStack;
    })
  }
}