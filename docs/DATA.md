# 数据层

所有可调内容都在 `data/` 下，由 `scripts/app/content.gd` 按 id 加载并缓存。代码里的默认值仍然保留；资源缺字段或加载失败时会退回默认值。

当前覆盖：敌人战斗参数与 AI 节奏、NPC 对话/站位、区域生成点、玩家移动/攻击/冲刺/灯爆参数。

## 敌人

`data/enemies/<id>.tres`，脚本类 `EnemyData`：

- `shadow_wisp`、`mist_crow`、`mist_warden`、`mist_bolt`、`mist_tide`
- 常用字段：`display_name`、`subtitle`、`max_hp`、`damage`、`chase_speed`、`lunge_speed`、`hover_speed`、`trigger_distance`、`attack_distance`、`keep_min` / `keep_max`、`altitude`、`bolt_speed`、`shock_damage`、`shock_radius`、`windup_time` / `lunge_time` / `recover_time`、`aim_time` / `fire_time`、`tide_windup_time` / `tide_time`、`life`
- 数值留 `-1` 表示不覆盖代码默认值。

## 对话

`data/dialogue/<id>.tres`，脚本类 `DialogueData`：

- `elder`、`girl`、`guide`
- 字段：`speaker`、`prompt_text`、`lines`、`body_scale`、`tint`、`kind`
- 站位字段：`position_x`、`z_offset`、`ground_z_offset`、`ground_lift`；`position_x = -999` 表示沿用代码里的站位。

## 玩家

`data/players/wanderer.tres`，脚本类 `PlayerData`：

- 字段：`max_hp`、`max_stamina`、`speed`、`accel`、`friction`、`jump_velocity`、`gravity`、`attack_*`、`heavy_*`、`dash_cost`、`heavy_cost`、`burst_cooldown`、`burst_damage`、`burst_radius`、`input_buffer`、`coyote_time`
- 数值留 `-1` 表示不覆盖代码默认值。

## 区域

`data/areas/<id>.tres`，脚本类 `AreaData`：

- 当前只有 `mistbound_pass`
- 字段：`player_spawn_x`、`shadow_xs`、`core_spots`、`core_heal`、`boss_x`、`peak_crow_xs`、`spirit_lantern_xs`、`shrine_x`、`shrine_z_offset`、`guide_x`

数组留空时沿用代码默认值。

## 新增内容

1. 在对应目录新建 `.tres`，`script` 指向 `scripts/data/` 下的资源类。
2. 用 `Content.enemy("id")` / `Content.dialogue("id")` / `Content.area("id")` / `Content.player("id")` 读取。
3. 跑 `godot_check`，再用 `godot_run` 看生成数量、血量和对话是否正确。
