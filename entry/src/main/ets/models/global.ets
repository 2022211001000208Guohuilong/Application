
// 数据模型定义
export interface Category {
  cate_id: number;
  parent_cate_id: number;
  cate_name: string;
  cate_icon?: string;
  is_show: number;
}

export interface GoodsInfo {
  goods_id: number;
  user_id: number;
  cate_id: number;
  goods_name: string;
  goods_desc: string;
  goods_pic: string;
  goods_new_level: number;
  goods_type: number;
  goods_price: number;
  exchange_want: string;
  goods_lng: number;
  goods_lat: number;
  goods_status: number;
  browse_count: number;
  create_time: string;
  update_time: string;
}

export interface SystemNotice {
  notice_id: number;
  notice_title: string;
  notice_content: string;
  is_top: number;
  is_show: number;
  create_time: string;
}

// 添加商品参数接口
export interface AddGoodsParams {
  user_id: number;
  cate_id: number;
  goods_name: string;
  goods_desc: string;
  goods_pic: string;
  goods_new_level: number;
  goods_type: number;
  goods_price: number;
  exchange_want: string;
  goods_lng: number;
  goods_lat: number;
}

// 编辑商品参数接口
export interface EditGoodsParams {
  goods_id: number;
  user_id: number;
  cate_id: number;
  goods_name: string;
  goods_desc: string;
  goods_pic: string;
  goods_new_level: number;
  goods_type: number;
  goods_price: number;
  exchange_want: string;
  goods_lng: number;
  goods_lat: number;
  goods_status: number;
}

// 聊天会话接口
export interface ChatSession {
  session_id: string;
  target_user_id: number;
  target_name: string;
  target_avatar: string;
  last_message: string;
  last_message_time: string;
  unread_count: number;
  goods_id: number;
  trade_status: 'normal' | 'pending' | 'confirmed' | 'completed' | 'cancelled';
}

// 用户信息接口
export interface UserInfo {
  user_id: number;
  user_account: string;
  user_pwd?: string;
  user_nickname: string;
  user_avatar: string;
  introduction: string;
  user_lng: number;
  user_lat: number;
  user_status: string;
  create_time: string;
  update_time: string;
}

// 消息接口
export interface Message {
  chat_id: number;
  goods_id:number;
  from_user_id: number;
  to_user_id: number;
  chat_content: string;
  chat_type: number;
  is_read: number;
  create_time: string;
}

// 消息助手消息额外数据接口
export interface ExtraData {
  sessionId?: string;
  goodsId?: number;
}

// 消息助手消息接口
export interface AssistantMessage {
  msg_id: number;
  user_id: number;
  msg_type: number;
  msg_content: string;
  related_id: number;
  is_read: number;
  create_time: string;
}

//收藏列表
export interface CollectData {
  collect_id: number;
  user_id: number;
  goods_id: number;
  collect_time: string;
}

// 交易申请表（适配goods_trade表）
export interface GoodsTrade {
  trade_id: number;
  from_user_id: number;
  to_user_id: number;
  goods_id: number;
  trade_type: number; // 1-购买，2-交换
  apply_price: number;
  apply_item: string;
  apply_desc: string;
  trade_status: number; // 1-待处理，2-已同意，3-已拒绝，4-已完成，5-已售罄
  create_time: string;
  handle_time: string;
}

// 交易参数
export interface TradeParams {
  trade_id: number;
  from_user_id: number;
  to_user_id: number;
  goods_id: number;
  trade_type: number;
  apply_price: number;
  apply_item: string;
  apply_desc: string;
  trade_status: number;
  create_time: string;
  handle_time: string;
}

export interface TradeApplyParams {
  from_user_id: number;
  to_user_id: number;
  goods_id: number;
  trade_type: number;
  exchange_type?: number; // 交换类型：1-当面交换，2-邮寄交换
  addr_id?: number; // 邮寄地址ID
  apply_price?: number;
  apply_item?: string;
  apply_desc?: string;
}

// 地址数据模型
export interface AddressInfo {
  addr_id: number;           // 地址ID（主键）
  user_id: number;           // 关联用户ID（外键）
  addr_name: string;         // 收货人姓名
  addr_phone: string;        // 收货人电话
  addr_detail: string;       // 详细地址
  is_default: number;        // 默认地址：0-否，1-是
  create_time: string;       // 创建时间
}

// 地址添加/编辑参数接口
export interface AddressParams {
  addr_id?: number;          // 地址ID，编辑时必填，添加时可选
  user_id: number;           // 用户ID
  addr_name: string;         // 收货人姓名
  addr_phone: string;        // 收货人电话
  addr_detail: string;       // 详细地址
  is_default: number;        // 默认地址：0-否，1-是
}

// 地址列表响应接口
export interface AddressListResult {
  code: number;
  message: string;
  data?: AddressInfo[];
}

// 单个地址响应接口
export interface AddressResult {
  code: number;
  message: string;
  data?: AddressInfo;
}

export interface UpdateUserParams {
  user_id: number;
  user_nickname: string;
  introduction: string;
  user_avatar: string;
}

export interface UpdatePasswordParams {
  user_id: number;
  old_password: string;
  new_password: string;
}

export interface SendMessageParams {
  user_id: number;
  msg_type: number;
  msg_content: string;
  related_id: number;
}

// 个性化推荐参数
export interface UserBehaviorParams {
  user_id: number;
  action_type: number;
  goods_id?: number;
  cate_id?: number;
  keyword?: string;
}

// 获取商品传参
export interface GetUserListParams {
  pagenum?: number,
  pagesize?: number,
  name?: string,
  user_id?: number,
  status?: string,
  cate_id?: number,
}
