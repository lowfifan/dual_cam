import os

class vivado_tcl:
    def __init__(self):
        self.path_dir = self.get_path()
        if not os.path.exists(self.path_dir['output_path']):
            os.makedirs(self.path_dir['output_path'])

    def get_path(self):
        path_dir = {}
        path_dir["current_path"] = os.path.dirname(os.path.realpath(__file__))
        path_dir["root_path"] = os.path.abspath(os.path.join(path_dir["current_path"], os.pardir))
        path_dir["output_path"] = os.path.join(path_dir["root_path"], "output")

        return path_dir
    
    def get_fileset(self):
        filesets = {}
        filesets["hdl_sources"] = []
        filesets["constraints"] = []

        for root, dirs, files in os.walk(self.path_dir["root_path"]):
            print(root, dirs, files)

        
    
if __name__ == "__main__":
    vt = vivado_tcl()
    vt.get_fileset()

    