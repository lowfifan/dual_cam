from vivado_tcl import vivado_tcl

if __name__ == "__main__":
    vt = vivado_tcl(
        top="dual_cam.sv",
        device_part="xczu2cg-sfvc784-2-i",
        project_name="dual_cam"
    )
