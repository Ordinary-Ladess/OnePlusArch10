#!/bin/bash
#I'll be using pseudo code to get an idea of how I'll make the logic run.
# based on: https://wiki.nura.eco/index.php?title=OnePlus_10_Pro_(oneplus-negroni)
#I'll sort it all out later.

#Another note for later, Linux equiv of DOS's ERRORLEVEL is $?, so MyApp; MyVar=$?

#will need to check os if outside the chroot, so the script must have support for self-calling
#Todo: Copypaste in chunks of my self-calling scripts in my scripts playground repo...
# https://stackoverflow.com/questions/19477682/bash-script-determine-vendor-and-install-system-apt-get-yum-etc

# Script configuration options for quicker editing (not yet implemented)
ScriptName=$0
echo $ScriptName
sleep 1
ArchArmstrap='https://ca.us.mirror.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz'
SourceKernelFrom=https://github.com/Xlie-Electronic-Customs/linux.git
KernelBranch=7.3-rc4
ChrootUser=person
ChrootUserPass=1234
echo config variables stage...

mainScript()
{
#if [ ! -d "../archphone"] # what was I thinking, lol... when git-cloned, and/or running, we're running in the working Dir.
  mkdir ./buildDir
  cd ./buildDir


# Download Xile's linux sources, todo, use variables for easier updating:
git clone --branch 7.3-rc4 --single-branch https://github.com/Xlie-Electronic-Customs/linux.git
#git clone --branch $KernelBranch --single-branch $SourceKernelFrom


#build the damn thing...
cd linux
make O=output ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j$(nproc) defconfig
make O=output ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j$(nproc) sm8450.config
make O=output ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j$(nproc)
make O=output ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- INSTALL_MOD_PATH=out-modules modules_install
cd ..
echo attempted the kernel compile, in 10 seconds CTRL+C exits
sleep 1
echo 9...
sleep 1
echo 8...
sleep 1
echo 7...
sleep 1
echo 6...
sleep 1
echo 5...
sleep 1
echo 4...
sleep 1
echo 3...
sleep 1
echo 2...
sleep 1
echo 1...
sleep 1


 curl -O 'https://ca.us.mirror.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz'
#curl -O $ArchArmstrap
echo attempted to get Archlinux bootstrap, in 10 seconds CTRL+C exits
sleep 1
echo 9...
sleep 1
echo 8...
sleep 1
echo 7...
sleep 1
echo 6...
sleep 1
echo 5...
sleep 1
echo 4...
sleep 1
echo 3...
sleep 1
echo 2...
sleep 1
echo 1...
sleep 1

# create rootfs
truncate -s 5G root.img
mkfs.ext4 root.img -L root
echo did the creating rootfs

# setup Arch Linux ARM root environment 
mkdir alarm
sudo tar -xzvf ArchLinuxARM-aarch64-latest.tar.gz -C alarm 
sudo pacman -Rc linux-aarch64 -r alarm
sudo cp linux/output/arch/arm64/boot/Image.gz alarm/boot/
sudo cp -r linux/output/out-modules/lib/modules/ alarm/usr/lib/
sudo rm alarm/etc/resolv.conf
sudo rm alarm/etc/mtab
sudo cp /etc/resolv.conf alarm/etc/resolv.conf
sudo cp /etc/mtab alarm/etc/mtab
sudo cp /etc/vconsole.conf alarm/etc/

# mount root.img and init prepare Arch Linux ARM environment
sudo mount root.img alarm/mnt

#copy script into chroot and put a file for chroot auto-detect logic
cp ../$ScriptName alarm/bin/
touch alarm/etc/chroot_test
echo This point is the point we do something like chroot workingdir init=this-script
#run chroot alarm with init=this-script

}


runInChroot()
{
# in here after sudo chroot alarm

mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
pacman-key --init 
pacman-key --populate archlinuxarm

sed -i -E 's/^#?(ParallelDownloads *= *).*/\150/; s/^#?(DisableSandboxFilesystem)/\1/; s/^#?(DisableSandboxSyscalls)/\1/' /etc/pacman.conf
echo -e "\n[xec]\nSigLevel = Optional TrustAll\nServer = https://xlie-electronic-customs.github.io/xec-arch-repo/" | tee -a /etc/pacman.conf
pacman -Qq | grep linux-firmware | pacman -Rns - --noconfirm
pacman -Syu archinstall

# install packages in to root.img
pacstrap -i /mnt pacman archlinuxarm-keyring systemd-sysvcompat networkmanager msm-firmware-loader msm-modem-uim-selection linux-firmware-oplus-negroni rmtfs-oplus tqftpserv

# install plasma-mobile
pacstrap -i /mnt sddm plasma-mobile plasma-desktop bluedevil spacebar qmlkonsole plasma-dialer plasma-settings kscreen plasma-nm

systemctl --root=/mnt enable sddm

# or

# install gnome
pacstrap -i /mnt gdm gnome modemmanager

systemctl --root=/mnt enable gdm


# install SSC
pacstrap -i /mnt hexagonrpc-xlie sensors-oplus-negroni
systemctl --root=/mnt enable hexagonrpcd-sdsp

sed -i '/SUBSYSTEM=="misc", KERNEL=="fastrpc-\(adsp\|sdsp\)\*", ENV{IIO_SENSOR_PROXY_TYPE}+=/ s/+="\(.*\)"/+="ssc-accel \1"/' /mnt/usr/lib/udev/rules.d/80-iio-sensor-proxy.rules

systemctl --root=/mnt enable NetworkManager
systemctl --root=/mnt enable ModemManager
systemctl --root=/mnt enable msm-modem-uim-selection
systemctl --root=/mnt enable bluetooth
systemctl --root=/mnt enable systemd-timesyncd
systemctl --root=/mnt enable msm-firmware-loader
systemctl --root=/mnt enable msm-firmware-loader-unpack
systemctl --root=/mnt enable rmtfs
systemctl --root=/mnt enable tqftpserv
useradd -R /mnt $ChrootUser -m -p $ChrootUserPass
# Need to make password pass to > passwd -R /mnt root

# build initramfs
sed -i -E 's/^MODULES=\(([^)]*)\)/MODULES=(phy-qcom-qmp-ufs)/; s/\<(microcode|autodetect|kms)\>//g; s/  +/ /g' /etc/mkinitcpio.conf
mkinitcpio -k /boot/Image.gz -g /boot/initramfs-linux.img
exit
}

postProcesses()
{
# put kernel modules in rootfs
sudo cp -r linux/output/out-modules/lib/modules/ alarm/mnt/lib/

# unmount root.img
sudo umount alarm/mnt

# get initramfs
sudo cp alarm/boot/initramfs-linux.img .
sudo chmod +rw initramfs-linux.img


#The VBMeta stages (Doesn't Nura get around this?
####################################
########################################
#######################################
####################################

# build vbmeta with verification disable flag
avbtool make_vbmeta_image --output vbmeta.img --flags 2

# build vendor_boot with mainline DTB
mkbootimg --header_version 4 --vendor_boot vendor_boot.img --dtb linux/output/arch/arm64/boot/dts/qcom/sm8450-oneplus-negroni.dtb --pagesize 4096

# build boot with kernel, ramdisk and cmdline
mkbootimg --kernel linux/output/arch/arm64/boot/Image.gz --ramdisk initramfs-linux.img --header_version 4 --pagesize 4096 --os_version 12.0.0 --os_patch_level 2026-03-00 --cmdline "console=tty0 root=LABEL=root rootwait rw bootconfig" -o boot.img

# build recovery with ramdisk (without mainline recovery you can catch bootloop)
mkbootimg --ramdisk initramfs-linux.img --header_version 4 --pagesize 4096 --os_version 12.0.0 --os_patch_level 2026-03-00 -o recovery.img

# convert root into android sparse image
img2simg root.img sparse_root.img
}

case $1 in
  ChrootMode)
  runInChroot
  ;;

  *)
  #automation logic goes here, mabe able to drop case logic for simpler use.... lunchtime thoughts as time runs out.
  #if exist /etc/chroot_detect
  #runInChroot()
  #exit
  #fi
  mainScript
  #
esac






