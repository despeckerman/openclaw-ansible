# A systemd container that behaves enough like a fresh VM to run the installer.
ARG IMAGE=debian:13
FROM ${IMAGE}
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y systemd systemd-sysv dbus sudo openssh-server iproute2 iptables python3 ca-certificates \
 && useradd -m -s /bin/bash admin \
 && echo 'admin ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/admin && chmod 0440 /etc/sudoers.d/admin
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
