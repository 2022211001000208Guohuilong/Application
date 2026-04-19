import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { draftData } from '../models/DraftData';
import { UserInfo } from '../models/global';
import { TokenStorage } from '../stores/User';
import { login } from '../services/ApiService';

export interface Data {
  user: UserInfo,
  token: string;  // 服务器返回的 JWT token
}
// 定义登录响应类型
export interface LoginResponse {
  code: number;
  message: string;
  data: Data
}

@Entry
@ComponentV2
struct Login {
  @Local userName: string = ''
  @Local password: string = ''
  @Local createDate: number = 0
  @Local userId: number = 0
  @Local rememberPassword: boolean = false // 添加记住密码选项
  @Local loading: boolean = false;
  @Local errorMsg: string = '';
  @Local loginSuccess: boolean = false;
  // 使用 @Local 装饰器连接 AppStorageV2，实现响应式更新
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local hasDraftData: boolean = false; // 是否有草稿数据
  @Local isLoadDraft: boolean = false;

  async aboutToAppear(): Promise<void> {
    this.errorMsg = '';
    this.loadDraft(); // 加载草稿
    this.hasDraftData = draftData.user_account.trim() !== '' && draftData.user_pwd !== ''//检查是否有草稿数据
  }

  // 加载草稿功能
  loadDraft(): void {
    try {
      // console.log('开始加载草稿数据...');

      // 检查是否有草稿数据
      if (draftData.user_account.trim() !== '' && draftData.user_pwd !== '') {
        this.rememberPassword = true
        this.restoreDraftData();
      } else {
        console.log('没有检测到草稿数据');
      }
    } catch (error) {
      console.error('加载草稿失败:', error);
    } finally {
      this.isLoadDraft = false
    }
  }

  // 恢复草稿数据
  restoreDraftData(): void {
    try {
      this.userName = draftData.user_account;
      this.password = draftData.user_pwd;
    } catch (error) {
      console.error('恢复草稿数据失败:', error);
    }
  }
  // 保存草稿功能
  saveDraft(): void {
    try {
      draftData.user_account = this.userName;
      draftData.user_pwd = this.password;
      draftData.saveTime = new Date().getTime();

      prompt.showToast({
        message: '账号已保存',
        duration: 1500
      });

      this.hasDraftData = true;
    } catch (error) {
      console.error('保存草稿失败:', error);
      prompt.showToast({
        message: '保存草稿失败',
        duration: 2000
      });
    }
  }

  // 清除草稿数据
  clearDraft(): void {
    try {
      // 重置用户草稿数据
      draftData.user_account = '';
      draftData.user_pwd = '';
      this.hasDraftData = false;
      console.log('草稿数据已清除');
      prompt.showToast({
        message: '草稿已清除',
        duration: 1500
      });
    } catch (error) {
      console.error('清除草稿失败:', error);
    }
  }

  //获取用户接口.
  private async Login() {
    this.loading = true;
    this.errorMsg = '';
    const res: LoginResponse = await login(this.userName, this.password)
    if (res.code === 200) {
      // 登录成功，保存登录信息到持久化存储
      if (res.data.token && res.data) {
        // 使用新的setToken方法，传递remember参数
        this.tokenStorage.setToken(res.data.token, res.data.user.user_id, res.data.user, this.rememberPassword);
        console.log('登录成功，token已保存到持久化存储');

        // 显示成功消息
        prompt.showToast({
          message: '登录成功',
          duration: 2000
        });

        // 跳转到主页面
        router.replaceUrl({
          url:'pages/Layout'
        });
      } else {
        this.errorMsg = '登录响应数据不完整';
        prompt.showToast({
          message: '登录失败：响应数据不完整',
          duration: 2000
        });
      }
    } else {
      this.errorMsg = res.message || '登录失败';
      prompt.showToast({
        message: res.message || '登录失败',
        duration: 2000
      });
    }
    this.loading = false;
    // try {
    //   const res: LoginResponse = await login(this.userName, this.password)
    //   if (res.code === 200) {
    //     // 登录成功，保存登录信息到持久化存储
    //     if (res.data.token && res.data) {
    //       // 使用新的setToken方法，传递remember参数
    //       this.tokenStorage.setToken(res.data.token, res.data.user.user_id, res.data.user, this.rememberPassword);
    //       console.log('登录成功，token已保存到持久化存储');
    //
    //       // 显示成功消息
    //       prompt.showToast({
    //         message: '登录成功',
    //         duration: 2000
    //       });
    //
    //       // 跳转到主页面
    //       router.replaceUrl({
    //         url:'pages/Layout'
    //       });
    //     } else {
    //       this.errorMsg = '登录响应数据不完整';
    //       prompt.showToast({
    //         message: '登录失败：响应数据不完整',
    //         duration: 2000
    //       });
    //     }
    //   } else {
    //     this.errorMsg = res.message || '登录失败';
    //     prompt.showToast({
    //       message: res.message || '登录失败',
    //       duration: 2000
    //     });
    //   }
    // } catch (error) {
    //   console.error('登录请求失败:', error);
    //   this.errorMsg = '网络请求失败，请检查网络连接';
    //   prompt.showToast({
    //     message: '网络请求失败，请检查网络连接',
    //     duration: 2000
    //   });
    // } finally {
    //   this.loading = false;
    // }
  }

  build() {
    Column({ space: 20 }) {
      Text('登录')
        .fontSize(30)
        .fontWeight(700)
        .margin({ bottom: 20 })

      // 错误消息提示
      if (this.errorMsg) {
        Text(this.errorMsg)
          .fontSize(14)
          .fontColor('#EF4444')
          .margin({ bottom: 20 })
      }

      // 用户名输入框
      TextInput({
        placeholder: '请输入账号',
        text: $$this.userName
      })
        .width(300)
        .onChange((value: string) => {
          this.userName = value
        })

      // 密码输入框
      TextInput({
        placeholder: '请输入密码',
        text: $$this.password,
      })
        .width(300)
        .type(InputType.Password)
        .onChange((value: string) => {
          this.password = value
        })
        .onSubmit(() => {
          if (this.rememberPassword) {
            this.saveDraft()
          } else {
            this.clearDraft()
          }
          this.Login()
        })
      Row() {
        Checkbox()
          .select(this.rememberPassword)
          .enabled(this.userName !== '' && this.password !== '')
          .onChange((value: boolean) => {
            this.rememberPassword = value
          })
        Text('自动登录')
          .fontSize(14)
      }
      .width(300)
      .justifyContent(FlexAlign.Start)

      Button(this.loading ? '登录中...' : '登录')
        .width('80%')
        .enabled(!this.loading)
        .onClick(() => {
          if (this.rememberPassword) {
            this.saveDraft()
          } else {
            this.clearDraft()
          }
          this.Login()
        })

      Row() {
        Text('没有账号？')
          .fontSize(14)
        Text('前往注册')
          .fontSize(14)
          .fontColor('#ff008fff')
          .onClick(() => {
            router.pushUrl({
              url: 'pages/Register'
            })
          })
      }
      .margin({ top: 20 })
    }
    .height('100%')
    .width('100%')
    .backgroundImage($r('app.media.background_img'))
    .backgroundImageSize(ImageSize.Cover)
    .justifyContent(FlexAlign.Center)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}