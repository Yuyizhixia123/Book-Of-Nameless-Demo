# 无名者之书 · Book Of Nameless

你在雨声中醒来，身边是停用的站台。有人问起你的名字。

这是一款中文像素风剧情探索 RPG。试玩版包含序章和第一章。可以沿着林道进入灰书镇，和居民谈话，到灰书馆登记，再循着手记里的线索探索森林。

## 下载试玩

**[下载 Windows x64 试玩版](https://github.com/Yuyizhixia123/Book-Of-Nameless-Demo/releases/latest/download/BookOfNameless-Windows-x64.zip)** · [版本记录和文件校验值](https://github.com/Yuyizhixia123/Book-Of-Nameless-Demo/releases)

将 ZIP 完整解压到同一个文件夹，双击 `BookOfNameless.exe`。请让同名的 `.pck` 资源包留在旁边。无需安装 Godot。此试玩版未经代码签名。

## 操作

| 按键 | 用途 |
| --- | --- |
| WASD 或方向键 | 移动，按住 Shift 慢走 |
| F | 和身边的人交谈、调查或进入房间 |
| 空格、回车或鼠标左键 | 推进对白 |
| J 或 Esc | 自由移动时打开旅途手记，查看线索、调节声音或存读档 |
| B | 打开行囊。用方向键选择物品，回车拿起和放下，Esc 取消 |
| R | 在手记里重温已解锁的记忆 |
| M | 在室内切换跟随视角和楼层全景 |

灰书馆登记时，点纸面选择落笔的位置，或按空格、回车在中央画圈。

**退出前**，可在手记里手动记录。换地图、推动剧情或整理物件后，等右上角出现「已记录」再关闭窗口。仅移动不会自动保存新位置。

## 用源码运行

下载并解压[源码 ZIP](https://github.com/Yuyizhixia123/Book-Of-Nameless-Demo/archive/refs/heads/main.zip)。用 [Godot 4.6.2 标准版](https://godotengine.org/download/archive/4.6.2-stable/) 导入 `project.godot`，等待资源导入完成，按 F5 从开场运行。源码里的对白和场景包含剧透。

Windows 包和本仓库的工程在同一台电脑上共用试玩进度。存档位于 `%APPDATA%\Godot\app_userdata\Book Of Nameless Demo`。

工程使用 Godot 引擎。引擎许可和随附组件的声明见 [GODOT-NOTICES.txt](GODOT-NOTICES.txt)。
