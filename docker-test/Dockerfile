# Moi truong test IPMICopy: Ubuntu 24.04 + XFCE tren X11 (Xvfb cho test tu dong,
# xrdp cho test tay bang Remote Desktop giong may that).
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 LC_ALL=C.UTF-8

RUN apt-get update && apt-get install -y --no-install-recommends \
        xfce4 xfce4-terminal xfconf dbus-x11 xvfb x11-utils \
        xrdp xorgxrdp \
        python3 python3-tk python3-pil python3-pil.imagetk \
        xdotool xclip ydotool wl-clipboard \
        fonts-dejavu-core sudo procps \
    && rm -rf /var/lib/apt/lists/*

COPY ipmicopy.deb /tmp/ipmicopy.deb
RUN apt-get update && apt-get install -y /tmp/ipmicopy.deb && rm -rf /var/lib/apt/lists/*

# user test, mat khau "tester" (dung de dang nhap RDP)
RUN useradd -m -s /bin/bash tester && echo 'tester:tester' | chpasswd \
    && echo startxfce4 > /home/tester/.xsession && chown tester: /home/tester/.xsession

COPY target_window.py run-tests.sh entrypoint.sh /opt/ipmitest/
RUN chmod +x /opt/ipmitest/*.sh

EXPOSE 3389
ENTRYPOINT ["/opt/ipmitest/entrypoint.sh"]
CMD ["test"]
