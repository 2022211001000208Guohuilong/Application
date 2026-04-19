import { GoodsInfo } from "../models/global";

// 定义 Goods相关 存储类
@ObservedV2
export class GoodsStorage {
  @Trace goods: GoodsInfo = {
    goods_id: 0,
    user_id: 0,
    cate_id: 0,
    goods_name: '',
    goods_desc: '',
    goods_pic: '',
    goods_new_level: 0,
    goods_type: 0,
    goods_price: 0,
    exchange_want: '',
    goods_lng: 0,
    goods_lat: 0,
    goods_status: 0,
    browse_count: 0,
    create_time: '',
    update_time: ''
  };
  @Trace goodsChange: boolean = false
}