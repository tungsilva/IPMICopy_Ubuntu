# IPMICopy

Ứng dụng cho Ubuntu giúp "dán" nội dung clipboard vào console KVM HTML5 của
IPMI/BMC (Supermicro, Dell iDRAC, HPE iLO, ASRock...). Các console này redirect
bàn phím/chuột nhưng **không hỗ trợ paste clipboard thật** — IPMICopy giả lập
gõ từng ký tự để "dán" nội dung vào, hỗ trợ cả Unicode/tiếng Việt.

## Cài đặt nhanh (khuyến nghị)

Tải file `.deb` đã build sẵn trong repo này và cài:

```bash
sudo apt install ./ipmicopy_1.4_all.deb
```

Package tự động:
- Cài GUI vào `/usr/bin/ipmicopy` và script gõ phím vào `/usr/bin/ipmicopy-paste`.
- Cài & bật service `ydotoold` (daemon giả lập bàn phím qua `/dev/uinput`).
- Thêm mục **IPMICopy** vào menu ứng dụng.
- **Lần đầu mở app**, tự động gắn phím tắt toàn cục `Ctrl+Alt+Shift+V`.

## Cách dùng

1. Mở app **IPMICopy** từ menu ứng dụng, bấm công tắc sang **ON**.
2. Copy nội dung cần dán ở máy host (`Ctrl+C`).
3. Click vào ô nhập trong console HTML5 (đảm bảo đang focus đúng chỗ).
4. Bấm `Ctrl+Alt+Shift+V`, buông tay, đợi khoảng 1 giây — nội dung sẽ được gõ
   ra như gõ tay thật.
5. Xong việc, mở lại app bấm **OFF** để tránh gõ nhầm vào cửa sổ khác.

## Vì sao dùng tổ hợp `Ctrl+Alt+Shift+V` thay vì `Ctrl+Alt+V`?

`Ctrl+Alt+V` rất dễ bị ứng dụng khác (VPN client, remote desktop, extension...)
chiếm giữ (global key grab) từ trước, khiến GNOME không đăng ký được phím tắt
này cho IPMICopy — biểu hiện là bấm phím không có phản ứng gì. Nếu
`Ctrl+Alt+Shift+V` cũng bị trùng, đổi tổ hợp khác trong **Settings → Keyboard
→ Custom Shortcuts** (tìm mục "IPMI Paste"), hoặc qua `gsettings` — xem mục
Troubleshooting bên dưới để kiểm tra xung đột.

## Build từ source

Yêu cầu: `libgtk-3-dev` không cần thiết nữa (đã bỏ bản C, dùng Python/Tkinter).

```bash
sudo apt install -y python3-tk python3-pil python3-pil.imagetk \
  ydotool wl-clipboard xdotool xclip dpkg-dev

# dung thu truoc khi dong goi
python3 ipmicopy_gui.py

# dong goi thanh .deb
rm -rf debbuild
mkdir -p debbuild/DEBIAN debbuild/usr/bin debbuild/usr/share/applications \
         debbuild/usr/share/ipmicopy debbuild/lib/systemd/system
cp ipmicopy_gui.py debbuild/usr/bin/ipmicopy
cp ipmicopy.sh debbuild/usr/bin/ipmicopy-paste
cp assets/logo.png debbuild/usr/share/ipmicopy/logo.png
chmod 755 debbuild/usr/bin/ipmicopy debbuild/usr/bin/ipmicopy-paste
# ... xem debbuild/DEBIAN/control va postinst mau trong repo
dpkg-deb --build --root-owner-group debbuild ipmicopy_<version>_all.deb
```

## Cấu trúc project

- `ipmicopy_gui.py` — app GUI (Tkinter), công tắc ON/OFF, tự gắn phím tắt.
- `ipmicopy.sh` — script thực thi việc đọc clipboard và gõ ký tự (chạy khi
  bấm phím tắt).
- `assets/logo.png` — logo hiển thị trong app.
- `debbuild/` — khung thư mục để đóng gói `.deb` (không commit thư mục build
  tạm, chỉ commit source).

## Tinh chỉnh qua biến môi trường

Set trực tiếp trong lệnh test, hoặc thêm `env VAR=value` vào đầu command của
custom shortcut nếu muốn cố định:

- `IPMICOPY_DELAY_MS` (mặc định `15`): độ trễ giữa mỗi ký tự khi gõ (ms). Tăng
  lên nếu console KVM bị rớt ký tự do lag mạng tới BMC.
- `IPMICOPY_STARTUP_DELAY_MS` (mặc định `900`): thời gian chờ sau khi bấm phím
  tắt trước khi bắt đầu gõ — cho kịp buông tay khỏi tổ hợp phím, tránh ký tự
  đầu bị dính modifier gây nhảy tab/workspace.

## Nếu máy dùng X11 thay vì Wayland

Script tự nhận diện qua `WAYLAND_DISPLAY` / `DISPLAY` (không tin
`XDG_SESSION_TYPE`, vì trong phiên Remote Desktop xrdp biến này hay bị rỗng hoặc
sai) và dùng `xdotool` + `xclip` thay vì `ydotool` + `wl-paste`. Có thể ép bằng
`IPMICOPY_SESSION=x11` hoặc `IPMICOPY_SESSION=wayland`.

### XFCE (vd. Remote Desktop qua xrdp)

XFCE không đọc phím tắt từ `gsettings`. Khi `XDG_CURRENT_DESKTOP` chứa `XFCE`,
app sẽ tự đăng ký phím tắt qua `xfconf-query` (channel
`xfce4-keyboard-shortcuts`). Kiểm tra:

```bash
xfconf-query -c xfce4-keyboard-shortcuts -l -v | grep ipmicopy
```

Nếu không thấy, thêm tay trong **Settings → Keyboard → Application Shortcuts**:
command `/usr/bin/ipmicopy-paste`, phím `Ctrl+Alt+Shift+V`.

## Troubleshooting

- **Bấm phím tắt không có phản ứng gì**: kiểm tra `gsettings get
  org.gnome.settings-daemon.plugins.media-keys custom-keybindings` xem có
  đúng 1 mục `ipmicopy` không (không bị trùng/thiếu). Nếu có, kiểm tra log:
  ```bash
  journalctl --user -u org.gnome.SettingsDaemon.MediaKeys.service --no-pager | grep -i "failed to grab"
  ```
  Dòng `Failed to grab accelerator for keybinding custom:.../ipmicopy/` nghĩa
  là tổ hợp phím đã bị app khác chiếm — đổi sang tổ hợp khác.
- **"Thiếu ydotool"**: chưa cài hoặc `ydotoold` chưa chạy — kiểm tra
  `systemctl status ydotoold`.
- **Không có gì được gõ ra, không báo lỗi**: clipboard đang trống, hoặc app
  đang ở trạng thái OFF — mở app kiểm tra công tắc.
- **Gõ ra ký tự sai/thiếu**: tăng `IPMICOPY_DELAY_MS`.
- **Bị nhảy lung tung giữa các cửa sổ/tab ngay sau khi gõ**: tăng
  `IPMICOPY_STARTUP_DELAY_MS`, đảm bảo buông hết tay khỏi tổ hợp phím tắt
  trước khi việc gõ bắt đầu.
