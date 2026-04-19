import {
  SystemNotice, AddGoodsParams, EditGoodsParams,
  TradeApplyParams,
  AddressParams,
  UpdateUserParams,
  UpdatePasswordParams,
  SendMessageParams,
  UserBehaviorParams,
  GetUserListParams
} from '../models/global'
import { AxiosResponse } from '@ohos/axios';
import { AppStorageV2 } from '@kit.ArkUI';
import request from '../utils/Request';
import { TokenStorage } from '../stores/User';

const tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!

/**
 * 登录
 */
export async function login(user_account: string, user_pwd: string) {
  const res: AxiosResponse = await request.get('/login', {
    params: {
      user_account: user_account,
      user_pwd: user_pwd
    }
  });
  // 登录成功后保存 token（保持向后兼容性）
  if (res.data.data?.token) {
    // 使用新的setToken方法，但不设置remember参数（由调用方决定）
    tokenStorage.setToken(res.data.data.token, res.data.data.user?.user_id, res.data.data.user, false);
    // console.log('登录成功，已保存 token', tokenStorage.token);
  }
  return res.data;
}

/**
 * 注册
 * @route POST /register
 */
interface User {
  user_account: string;
  user_pwd: string;
}
export async function register(user_account: string, user_pwd: string) {
  const params: User = {
    user_account: user_account,
    user_pwd: user_pwd
  }
  const res: AxiosResponse = await request.post('/register', params)
  return res.data
}

/**
 * 修改密码
 * @route POST /user/change-password
 */
export async function changePassword(data: UpdatePasswordParams) {
  const res: AxiosResponse = await request.post('/user/change-password', data)
  return res.data
}

/**
 * 获取用户信息
 * @route GET /user/list
 */
export async function getUserList() {
  const res: AxiosResponse = await request.get('/user/list')
  return res.data
}

/**
 * 获取用户信息
 * @route GET /user/info
 * @query {number} user_id 用户ID（必填）
 */
export async function getUserInfo(userId: number) {
  const res: AxiosResponse = await request.get('/user/info', {
    params: {
      user_id: userId
    }
  })
  return res.data
}

/**
 * 获取商品列表
 * @param categoryId 分类ID，0表示全部
 * @returns Promise<GoodsInfo[]> 商品列表
 */
export async function getGoods(params?: GetUserListParams) {
  const res: AxiosResponse = await request.get('/goods', { params: params })
  console.log('数据', JSON.stringify(res.data))
  return res.data
}

export async function getRecommendGoods(user_id: number, limit: number = 20, cate_id: number = 0) {
  const res: AxiosResponse = await request.get('/goods/recommend', {
    params: {
      user_id,
      limit,
      cate_id
    }
  })
  // console.log('推荐参数1', JSON.stringify(res.data))
  return res.data
}

export async function reportUserBehavior(params: UserBehaviorParams) {
  const res: AxiosResponse = await request.post('/behavior/report', params)
  // console.log('推荐参数', JSON.stringify(res.data))
  return res.data
}

/**
 * 获取商品信息
 * @route GET /user/info
 * @query {number} user_id 用户ID（必填）
 */
export async function getGoodsInfo(goods_id: number) {
  const res: AxiosResponse = await request.get('/goods/info', {
    params: {
      goods_id: goods_id
    }
  })
  return res.data
}

/**
 * 获取分类列表（恢复完整校验逻辑）
 * @returns Promise<Category[]> 分类列表
 */
export async function getCategory() {
  const res: AxiosResponse = await request.get('/goodsCate')
  return res.data
}

/**
 * 获取公告列表（恢复完整校验逻辑）
 * @returns Promise<Category[]> 公告列表
 */
export async function getNoticeList(): Promise<SystemNotice[]> {
  const res: AxiosResponse = await request.get('/notice')
  return res.data.data
}

/**
 * 浏览量加1
 */
export async function incrementBrowseCount(goods_id: number) {
  const res: AxiosResponse = await request.get('/goods/view', {
    params: {
      goods_id: goods_id
    }
  })
  return res.data
}

/**
 * 添加商品
 * @param goodsData 商品数据
 * @returns Promise<boolean> 是否添加成功
 */
export async function addGoods(goodsData: AddGoodsParams): Promise<boolean> {
  const res: AxiosResponse = await request.post('/goods/add', goodsData)
  console.log('错误', JSON.stringify(res))
  return res.data.code === 200
}

/**
 * 编辑闲置物品
 * @route POST /goods/edit
 * @param goodsData 商品数据（包含goods_id和user_id）
 * @returns Promise<boolean> 是否编辑成功
 */
export async function editGoods(goodsData: EditGoodsParams): Promise<boolean> {
  const res: AxiosResponse = await request.post('/goods/edit', goodsData)
  return res.data
}

/**
 * 发送消息通知
 * @route POST /user/message
 */
export async function sendMessage(params: SendMessageParams) {
  const res: AxiosResponse = await request.post('/message/send', params)
  return res.data
}

/**
 * 获取消息列表（恢复完整校验逻辑）
 */
export async function getMessages(userId: number) {
  const res: AxiosResponse = await request.get('/messages', {
    params: {
      user_id: userId
    }
  })
  return res.data
}


/**
 * 标记消息为已读
 * @route POST /messages/read
 */
// 标记消息已读请求参数接口
interface MarkMessageReadParams {
  msg_id: number;
  user_id: number;
}
export async function markMessageAsRead(msg_id: number, user_id: number) {
  const params: MarkMessageReadParams = {
    msg_id: msg_id,
    user_id: user_id
  }
  const res: AxiosResponse = await request.post('/messages/read', params)
  return res.data
}

/**
 * 获取聊天列表
 * @route GET /chat/list
 * @query {number} user_id 用户ID（必填）
 */
export async function getChatList(userId: number) {
  const res: AxiosResponse = await request.get('/chat/list', {
    params: {
      user_id: userId
    }
  })
  return res.data
}

/**
 * 发送消息
 * @route POST /chat/send
 */
interface SendChatMessageParams {
  goods_id: number;
  from_user_id: number;
  to_user_id: number;
  chat_content: string;
  chat_type: number
}
export async function sendChatMessage(goods_id: number, from_user_id: number, to_user_id: number, chat_content: string, chat_type: number) {
  const params: SendChatMessageParams = {
    goods_id: goods_id,
    from_user_id: from_user_id,
    to_user_id: to_user_id,
    chat_content: chat_content,
    chat_type: chat_type
  }
  const res: AxiosResponse = await request.post('/chat/send', params)
  return res.data
}

/**
 * 已读聊天消息
 * @route POST /chat/read
 */
interface markChatParams {
  from_user_id: number;
  to_user_id: number;
}
export async function markChatAsRead(from_user_id: number, to_user_id: number) {
  const params: markChatParams = {
    from_user_id: from_user_id,
    to_user_id: to_user_id
  }
  const res: AxiosResponse = await request.post('/chat/read', params)
  // console.log('反馈', JSON.stringify(res.data))
  return res.data
}

/**
 * 已读所有消息
 * @route POST /chat/read
 */
interface markAllParams {
  user_id: number;
}
export async function markAllAsRead(user_id: number) {
  const params: markAllParams = {
    user_id: user_id,
  }
  const res: AxiosResponse = await request.post('/all/read', params)
  return res.data
}

/**
 * 获取用户收藏列表
 * @route GET /goods/collect
 * @query {number} user_id 用户ID（必填）
 */
export async function getUserCollect(userId: number) {
  const res: AxiosResponse = await request.get('/collect', {
    params: {
      user_id: userId
    }
  })
  // console.log('详情页111', JSON.stringify(res.data))
  return res.data
}

/**
 * 新增收藏
 * @route POST /goods/collect/add
 */
interface CollectParams {
  user_id: number;
  goods_id: number;
}
export async function addCollect(user_id: number, goods_id: number) {
  const params: CollectParams = {
    user_id: user_id,
    goods_id: goods_id
  }
  const res: AxiosResponse = await request.post('/collect/add', params)
  // console.log('数据111', JSON.stringify(res.data))
  return res.data
}

/**
 * 取消收藏
 * @route POST /goods/collect/delete
 */
export async function deleteCollect(user_id: number, goods_id: number) {
  const params: CollectParams = {
    user_id: user_id,
    goods_id: goods_id
  }
  const res: AxiosResponse = await request.post('/collect/delete', params)
  return res.data
}

/**
 * 提交交易申请
 * @route POST /trade/apply
 */
export async function applyTrade(params: TradeApplyParams) {
  const res: AxiosResponse = await request.post('/trade/apply', params)
  return res.data
}

/**
 * 判断是否已有交易申请
 * @route GET /trade/get
 */
export async function getTrade(from_user_id: number, goods_id: number) {
  const res: AxiosResponse = await request.get('/trade/get', {
    params: {
      from_user_id: from_user_id,
      goods_id: goods_id
    }
  })
  return res.data
}

/**
 * 获取交易列表
 * @route GET /trade/list
 */
export async function getTradeList(user_id: number) {
  const res: AxiosResponse = await request.get('/trade/list', {
    params: {
      user_id: user_id
    }
  })
  return res.data
}

/**
 * 处理交易申请
 * @route POST /trade/handle
 */
interface HandleTrade {
  trade_id: number;
  to_user_id: number;
  trade_status: number;
}
export async function handleTrade(trade_id: number, to_user_id: number, trade_status: number) {
  const params: HandleTrade = {
    trade_id: trade_id,
    to_user_id: to_user_id,
    trade_status: trade_status
  }
  const res: AxiosResponse = await request.post('/trade/handle', params)
  return res.data
}

// ==================== 地址管理相关API ====================

/**
 * 获取用户地址列表
 * @route GET /address/list
 * @query {number} user_id 用户ID（必填）
 */
export async function getAddressList(userId: number) {
  const res: AxiosResponse = await request.get('/address/list', {
    params: {
      user_id: userId
    }
  })
  return res.data
}

/**
 * 添加地址
 * @route POST /address/add
 */
export async function addAddress(params: AddressParams) {
  const res: AxiosResponse = await request.post('/address/add', params)
  return res.data
}

/**
 * 编辑地址
 * @route POST /address/edit
 */
export async function editAddress(params: AddressParams) {
  const res: AxiosResponse = await request.post('/address/edit', params)
  return res.data
}

/**
 * 删除地址
 * @route POST /address/delete
 */
interface DeleteAddressParams {
  addr_id: number;
  user_id: number;
}
export async function deleteAddress(addr_id: number, user_id: number) {
  const params: DeleteAddressParams = {
    addr_id: addr_id,
    user_id: user_id
  }
  const res: AxiosResponse = await request.post('/address/delete', params)
  return res.data
}

/**
 * 设置默认地址
 * @route POST /address/set-default
 */
interface SetDefaultAddressParams {
  addr_id: number;
  user_id: number;
}
export async function setDefaultAddress(addr_id: number, user_id: number) {
  const params: SetDefaultAddressParams = {
    addr_id: addr_id,
    user_id: user_id
  }
  const res: AxiosResponse = await request.post('/address/set-default', params)
  return res.data
}

// ==================== 用户信息相关API ====================

/**
 * 更新用户信息
 * @route POST /user/update
 */
export async function updateUserInfo(params: UpdateUserParams) {
  const res: AxiosResponse = await request.post('/user/update', params)
  return res.data
}
