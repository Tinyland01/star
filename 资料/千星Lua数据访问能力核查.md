# 千星客户端 Lua 数据访问能力核查

核查日期：2026-11-25。范围为当前公开综合指南、客户端Lua UI脚本公共API、客户端控件与客户端脚本说明、自定义变量说明及更新记录；未进行游戏内接口探测，不把文档未列出的能力认定为引擎绝对不存在。

## 核心结论

公开Lua接口可主动读取系统关卡、当前玩家、当前角色的全局自定义变量，支持列表、字典、结构体；没有发现按任意场景实体ID/GUID读取位置、生命、组件或自定义变量的公开Lua方法。当前可查询场景数据的客户端节点图，与客户端Lua脚本是不同的执行接口。

## 自定义变量

签名：game.GetGlobalCustomVariableValue(entityType: CustomVariableEntityType, customVariableName: string) -> any。
实体类型枚举仅列出Level、PlayerSelf、AvatarSelf。它们不接收任意Entity参数，PlayerSelf不是任意玩家编号。
这些变量是创作者自定义的数据，接口不是自动枚举玩家所有属性的接口。
script:RegisterCustomVariableChangedHandler监听变化，但回调只给目标类型和变量名，需要重新读取值。
仅在实体变量组件预先定义的变量会被同步到本地；服务端动态新建变量不能依此保证客户端读取。容器原地修改与客户端同步、回调时序须实测。
复杂结构的具体Lua返回表示、索引与字段访问方式公开说明不足，不能直接把设计草图视为已验证代码。

## 信号

script:RegisterServerSignalHandler接收服务端信号，回调提供信号名、参数数组。
服务端使用“发送客户端脚本信号”节点，指定目标玩家。
game.ServerSignal创建客户端到服务端信号。参数支持整数、浮点数、字符串、布尔、三维向量、GUID、实体、元件ID、配置ID及其列表。
AddEntity(entityValue: integer)和AddGuid(guidValue: integer)的参数为整数标识，不是具有GetPosition或GetCustomVariable方法的场景对象。
ParamType未列出直接发送字典或结构体的信号参数，不能根据变量读取支持结构体就推断信号也支持。

## 可主动查询的数据分类

1. UI：根控件、指定运行时ID控件、子控件和层级、控件名称/ID/模板索引/激活可见状态、位置尺寸锚点缩放旋转、文本及字体颜色描边对齐、图片及填充遮罩、网格数量滚动与间距、按钮交互、关联脚本等。
2. 输入：鼠标/触点UI坐标与位移、设备类型、按键事件、手柄左右摇杆轴、手柄聚焦控件与导航事件。这里不是世界射线命中或建筑世界坐标。
3. 环境：时停状态、单人时停控制、关卡模式、试玩状态、语言、本地化文本、自行播放的2D音效是否存活。
4. 脚本：宿主UI、脚本映射ID/路径/启用存活状态、配置参数GetParam、其他UI脚本访问、生命周期回调和本地Lua变量。
5. 外部玩法信息：只能来自支持读取的全局变量、服务端传入信号或预配置数据；可在Lua中任意组织算法和内存数据。

## 未找到的直接场景操作接口

- 按ID/GUID查场景实体对象、枚举所有建筑或士兵。
- 任意实体位置旋转、生命值、移速、组件、自定义变量读取。
- 当前世界射线、世界到屏幕转换、寻路或路径长度。
- 在世界创建/删除单位、直接修改驻兵/归属/士气、直接下达造物移动命令。

以上只表示当前公开Lua API未列出；相关能力部分可在节点图完成，再将结果提供给Lua。

## Lua运行与计算

Lua5.3；可组织table、计算距离/评分/预计行军、排序与维护历史。OnUpdate(dt)不受时停影响；OnLevelUpdate(dt)受时停影响；EnableUpdate控制更新。AI建议在受关卡时停影响的更新里累计间隔，而非逐帧进行完整决策。
公开限制：string.dump、io.*、coroutine.*不可用；os仅开放time/date/clock/difftime；debug仅开放traceback。不能依赖io将AI内存表直接保存为本地存档。
客户端控件容器隐藏或销毁会导致其中控件销毁；传送/重连会重建控件；AI内存不能当服务端持久状态。

## 对本项目的最小可行方案

- 保留对局管理器负责地图按需生成、建筑与阵营实体登记。
- 初始化时提供固定建筑编号与位置，Lua缓存距离。
- 每轮决策前服务端读取少量动态字段，写入系统关卡预定义变量，Lua主动读取。
- 订单初始化完成时只通知Lua一次；记录与预计到达、过期清理由Lua负责，不修改士兵生命周期。
- Lua返回决策意图，服务端校验归属、驻兵、目标有效性后执行现有节点逻辑。
- 数据同步先验证少数基本列表或小结构，确认格式和同步行为后再扩大；无需预先搭建庞大消息系统。

## 当前公开game函数完整清单

- `game.DestroyClientUIControl`
- `game.FindClientUIRoot`
- `game.GetClientUIControl`
- `game.GetClientUIRoots`
- `game.GetControllerFocus`
- `game.GetControllerLeftStickAxis`
- `game.GetControllerRightStickAxis`
- `game.GetCursorUIPos`
- `game.GetDevice`
- `game.GetGlobalCustomVariableValue`
- `game.GetLanguageType`
- `game.GetStageMode`
- `game.GetText`
- `game.GetUICanvasSize`
- `game.InstantiateClientUIControl`
- `game.IsAudioAlive`
- `game.IsLevelTimePaused`
- `game.IsTestPlay`
- `game.PauseLevelTime`
- `game.PlayAudio2D`
- `game.PrintClientUITree`
- `game.ServerSignal`
- `game.SetControllerFocus`
- `game.StopAudio`
- `game.Tween`
- `game.TweenSequence`

## 来源

- 客户端Lua UI公共API：https://act.mihoyo.com/ys/ugc/tutorial/detail/mhtakr07vej4
- 客户端控件与脚本：https://act.mihoyo.com/ys/ugc/tutorial/detail/mhbgxf0nynww
- 自定义变量：https://act.mihoyo.com/ys/ugc/tutorial/detail/mhso1b9wjica
- 版本更新记录：https://act.mihoyo.com/ys/ugc/tutorial/detail/mhs2w008wf14

原始文档内容从官方静态资源textMap.json读取，并交叉检查整个文档集合的Lua和接口名称引用。
