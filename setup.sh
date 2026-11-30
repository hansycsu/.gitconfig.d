#!/usr/bin/env bash
set -e

# ==========================================
# 階段一: 環境定位與防呆檢查
# ==========================================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXPECTED_DIR="$HOME/.config/git"

# 正規化路徑比對(處理 Windows Git Bash 下路徑格式差異)
REAL_SCRIPT_DIR="$(cd "$SCRIPT_DIR" && pwd -P)"
mkdir -p "$HOME/.config"
REAL_EXPECTED_DIR="$(cd "$HOME/.config" && pwd -P)/git"

echo "=========================================="
echo "   團隊 Git 設定檔初始化腳本 (setup.sh)"
echo "=========================================="

if [[ "$REAL_SCRIPT_DIR" != "$REAL_EXPECTED_DIR" ]]; then
    echo "[錯誤] 目前資料夾位於: $SCRIPT_DIR"
    echo "             預期位置: $EXPECTED_DIR"
    echo "已取消安裝"
    exit 1
fi

# ==========================================
# 階段二: 處理既有的 ~/.gitconfig
# ==========================================
OLD_NAME=""
OLD_EMAIL=""
LEGACY_GITCONFIG="$HOME/.gitconfig"

if [[ -f "$LEGACY_GITCONFIG" ]]; then
    echo ""
    echo "[偵測] 發現家目錄存在舊的 ~/.gitconfig"

    # 預先提取舊的身份資訊, 稍後自動帶入預設值
    OLD_NAME="$(git config --file "$LEGACY_GITCONFIG" user.name 2>/dev/null || true)"
    OLD_EMAIL="$(git config --file "$LEGACY_GITCONFIG" user.email 2>/dev/null || true)"

    # 備份
    BACKUP_FILE="${LEGACY_GITCONFIG}.bak.$(date +%Y%m%d_%H%M%S)"
    mv "$LEGACY_GITCONFIG" "$BACKUP_FILE"
    echo "  -> 已備份至: $BACKUP_FILE"
    echo "  -> (若舊檔內有其他個人設定, 可稍後手動複製到 ~/.config/git/local)"
fi

# ==========================================
# 階段三: 建立基礎入口檔(不覆蓋原則)
# ==========================================
echo ""
echo "[步驟 1/3] 檢查基礎設定檔..."

# 1. 建立 config 入口
if [[ ! -f "$SCRIPT_DIR/config" ]]; then
    cp "$SCRIPT_DIR/templates/config" "$SCRIPT_DIR/config"
    echo "  -> 已建立 config (由 templates/config 複製)"
else
    echo "  -> config 已存在, 跳過"
fi

# 2. 建立空白 local 檔
if [[ ! -f "$SCRIPT_DIR/local" ]]; then
    touch "$SCRIPT_DIR/local"
    echo "  -> 已建立空白 local 覆蓋檔"
else
    echo "  -> local 已存在, 跳過"
fi

# ==========================================
# 階段四: 互動式初始化個人設定
# ==========================================
echo ""
echo "[步驟 2/3] 設定個人專屬檔案..."

# 1. 設定 user (姓名與信箱)
if [[ ! -f "$SCRIPT_DIR/user" ]]; then
    cp "$SCRIPT_DIR/templates/user" "$SCRIPT_DIR/user"
    echo "  請輸入 Git 個人資訊: "

    if [[ -n "$OLD_NAME" ]]; then
        read -rp "  姓名 [按 Enter 沿用 $OLD_NAME]: " input_name
        FINAL_NAME="${input_name:-$OLD_NAME}"
    else
        read -rp "  姓名: " FINAL_NAME
    fi

    if [[ -n "$OLD_EMAIL" ]]; then
        read -rp "  信箱 [按 Enter 沿用 $OLD_EMAIL]: " input_email
        FINAL_EMAIL="${input_email:-$OLD_EMAIL}"
    else
        read -rp "  信箱: " FINAL_EMAIL
    fi

    [[ -n "$FINAL_NAME" ]] && git config --file "$SCRIPT_DIR/user" user.name "$FINAL_NAME"
    [[ -n "$FINAL_EMAIL" ]] && git config --file "$SCRIPT_DIR/user" user.email "$FINAL_EMAIL"
    echo "  -> 已寫入 user 設定檔"
else
    echo "  -> user 已存在, 跳過"
fi

# 2. 動態掃描並選擇 tools 範本
if [[ ! -f "$SCRIPT_DIR/tools" ]]; then
    echo ""
    echo "  請選擇慣用的編輯器 / Diff 工具範本: "
    TOOLS_TEMPLATES=()
    for f in "$SCRIPT_DIR/templates"/tools-*; do
        [[ -e "$f" ]] && TOOLS_TEMPLATES+=("$f")
    done

    if [[ ${#TOOLS_TEMPLATES[@]} -gt 0 ]]; then
        echo "    0) 暫時略過 (不建立 tools)"
        for i in "${!TOOLS_TEMPLATES[@]}"; do
            tpl_name="$(basename "${TOOLS_TEMPLATES[$i]}")"
            display_name="${tpl_name#tools-}"
            echo "    $((i + 1))) $display_name"
        done

        read -rp "  請輸入編號 [預設 0]: " tool_choice
        tool_choice="${tool_choice:-0}"

        if [[ "$tool_choice" =~ ^[0-9]+$ ]] && (( tool_choice >= 1 && tool_choice <= ${#TOOLS_TEMPLATES[@]} )); then
            selected_tpl="${TOOLS_TEMPLATES[$((tool_choice - 1))]}"
            cp "$selected_tpl" "$SCRIPT_DIR/tools"
            echo "  -> 已套用 $(basename "$selected_tpl") 至 tools"
        else
            echo "  -> 已略過 tools 設定 (之後可從 templates/ 自行複製)"
        fi
    else
        echo "  -> templates/ 中無 tools-* 範本, 略過"
    fi
else
    echo "  -> tools 已存在, 跳過"
fi

# 3. 選用 security (GPG / SSH 簽章設定)
if [[ ! -f "$SCRIPT_DIR/security" ]]; then
    echo ""
    read -rp "  是否需要建立 security 設定檔 (用於 GPG/SSH Commit 簽章)? (y/N): " sec_ans
    if [[ "$sec_ans" =~ ^[Yy]$ ]]; then
        cp "$SCRIPT_DIR/templates/security" "$SCRIPT_DIR/security"
        echo "  -> 已建立 security, 請記得編輯該檔案填入你的金鑰資訊"
    else
        echo "  -> 已略過 security 設定"
    fi
else
    echo "  -> security 已存在, 跳過"
fi

# ==========================================
# 階段五: 結果驗證與使用指引
# ==========================================
echo ""
echo "[步驟 3/3] 驗證目前生效的 Git 設定..."
echo "------------------------------------------"
CURRENT_NAME="$(git config user.name || echo '未設定')"
CURRENT_EMAIL="$(git config user.email || echo '未設定')"
NAME_ORIGIN="$(git config --show-origin user.name 2>/dev/null | awk '{print $1}' || echo '未知')"

echo "  目前身分 : $CURRENT_NAME <$CURRENT_EMAIL>"
echo "  設定來源 : $NAME_ORIGIN"
echo "------------------------------------------"
echo "安裝完成！常用維護指令: "
echo "  * 檢視所有設定與來源 : git config --list --show-origin"
echo "  * 更新團隊共用設定   : git -C ~/.config/git pull"
echo "  * 新增個人覆蓋設定   : 編輯 ~/.config/git/local"
echo "=========================================="
