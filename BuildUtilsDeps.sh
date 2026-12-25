#!/bin/bash
#Temporary script for when I keep restoring the VM, I get the tools back, because the main script needs to pull in all the missing tools on user installs.
# May justdo this later: 
#echo -e "This script needs the password for sudo,"
# echo -n "please type password and press enter: "
# read BUILD_SUDO_PASSWORD
# echo $BUILD_SUDO_PASSWORD |sudo -v -S
sudo -v -S
sudo pacman -Syyu
sudo pacman -S base-devel aarch64-linux-gnu-gcc qemu-user-static qemu-user-static-binfmt


