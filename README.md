## Quick Start

```bash
cd python
python3 build_zynq.py --jobs 12

# Source PetaLinux tools
source /tools/Xilinx/PetaLinux/settings.sh

# Create project
cd /home/ycheng/repos/dual_cam
petalinux-create -t project --template zynqMP -n petalinux_dual_cam
cd petalinux_dual_cam
