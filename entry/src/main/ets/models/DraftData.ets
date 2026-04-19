import { PersistenceV2, Type } from '@kit.ArkUI';
import { UserInfo } from './global';

// 位置信息接口
interface LocationInfo {
  lng: number;
  lat: number;
  address?: string;
}

// 草稿数据类
@ObservedV2
export class DraftData {
  @Trace goodsName: string = '';
  @Trace goodsPrice: string = '';
  @Trace exchangeWant: string = '';
  @Trace goodsDescription: string = '';
  @Trace selectedCategory: number = -1;
  @Trace goodsNewLevel: number = 3; // 默认中等新旧程度
  @Trace goodsType: number = 3; // 默认可换可卖
  @Trace selectedImages: string[] = [];
  @Trace currentLocation: LocationInfo = { lng: 0, lat: 0, address: '' };
  @Trace currentStep: number = 1; // 分步表单当前步骤
  @Trace saveTime: number = 0; // 保存时间戳

  //用户相关
  @Trace token: string = ''
  @Trace userInfo: UserInfo = {
    user_id: 0,
    user_account: '',
    user_pwd: '',
    user_nickname: '',
    user_avatar: '',
    introduction: '',
    user_lng: 0,
    user_lat: 0,
    user_status: '',
    create_time: '',
    update_time: ''
  }
  @Trace user_account: string = ''
  @Trace user_pwd: string = ''

  // login(token: string, userInfo: UserInfo) {
  //   this.token = token
  //   this.userInfo = userInfo
  // }
  //
  // logout() {
  //   this.token = ''
  //   this.userInfo = {
  //     user_id: 0,
  //     user_account: '',
  //     user_pwd: '',
  //     user_nickname: '',
  //     user_avatar: '',
  //     introduction: '',
  //     user_lng: 0,
  //     user_lat: 0,
  //     user_status: '',
  //     create_time: '',
  //     update_time: ''
  //   }
  // }

  constructor() {
    this.saveTime = new Date().getTime();
  }
}

// 创建持久化草稿数据实例
export const draftData: DraftData = PersistenceV2.connect(DraftData, 'addIdleDraft', () => new DraftData())!;