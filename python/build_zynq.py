import os
import sys
import argparse

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from vivado_tcl_zynq import vivado_tcl

def build_fpga(args):
    """Build FPGA bitstream"""
    print("=" * 60)
    print("Building Zynq UltraScale+ Dual Camera FPGA Design")
    print("=" * 60)
    
    root_path = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    bd_tcl_file = os.path.join(root_path, "src", "bd", "create_zynq_bd.tcl")
    
    if not os.path.exists(bd_tcl_file):
        print(f"ERROR: Block design TCL file not found: {bd_tcl_file}")
        return False
    
    try:
        vt = vivado_tcl(
            top="zynq_dual_cam_top.sv",
            device_part="xczu2cg-sfvc784-2-i",
            project_name="dual_cam",
            use_block_design=True,
            bd_tcl_file=bd_tcl_file,
            parallel_jobs=args.jobs
        )
        
        # Check if bitstream exists
        bitstream_path = os.path.join(root_path, 'output', 'dual_cam.bit')
        xsa_path = os.path.join(root_path, 'output', 'dual_cam.xsa')
        
        if not os.path.exists(bitstream_path):
            print("\n" + "=" * 60)
            print("ERROR: Build failed - bitstream not generated")
            print("=" * 60)
            return False
        
        print("\n" + "=" * 60)
        print("FPGA Build Complete!")
        print("=" * 60)
        print(f"Bitstream: {bitstream_path}")
        print(f"XSA file: {xsa_path}")
        print("\nNext steps:")
        print("1. Create PetaLinux project using the XSA file")
        print("2. Configure PetaLinux for SSH access")
        print("3. Build and deploy to SD card")
        return True
        
    except Exception as e:
        print(f"\nERROR: Build failed with exception: {e}")
        import traceback
        traceback.print_exc()
        return False


def main():
    parser = argparse.ArgumentParser(
        description='Build Zynq UltraScale+ Dual Camera FPGA Design'
    )
    parser.add_argument(
        '--jobs', '-j',
        type=int,
        default=12,
        help='Number of parallel jobs for Vivado (default: 12)'
    )
    
    args = parser.parse_args()
    
    
    # Build FPGA
    success = build_fpga(args)
    
    return 0 if success else 1

if __name__ == "__main__":
    sys.exit(main())
