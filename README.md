# 團隊共用 Git 設定檔

本專案集中管理團隊共用的 Git 規範與常用縮寫(`alias`), 並將個人身份、工具與自訂設定隔離在本機, 避免互相覆蓋

## 安裝方法

請開啟終端機 (Windows 請使用 **Git Bash**), 依序執行以下兩個步驟:

### 1. Clone 到指定路徑

> 注意: 請務必將專案放在 `~/.config/git`, Git 才能自動讀取設定

```bash
git clone https://github.com/hansycsu/git-config.git ~/.config/git
```

### 2. 執行初始化腳本

```bash
bash ~/.config/git/setup.sh
```

腳本會自動引導完成以下設定 (不會覆蓋既有的個人設定):

* 將舊的 `~/.gitconfig` 改名備份
* 建立個人姓名與信箱
* 選擇偏好的編輯器與 Diff 工具範本

---

## 日常維護與個人自訂

### 更新團隊最新設定
```bash
git -C ~/.config/git pull
```

### 新增個人專屬設定
直接編輯 `~/.config/git/local` (此檔案不進版控, 且權重最高, 可覆蓋團隊預設值), 或照常使用 `git config --global` 指令

### 檢查目前生效的設定與來源
```bash
git config --list --show-origin
```

## 目錄結構說明

* 團隊版控(共用): `main`、`common`、`alias`、`templates/`
* 個人本機(已加入 `.gitignore`): `config`、`user`、`tools`、`security`、`local`
