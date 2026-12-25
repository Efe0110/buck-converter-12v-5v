% CREATE_PROJECT  Creates the MATLAB project (.prj), builds the model and adds the files.
root = fileparts(fileparts(mfilename('fullpath')));
if isempty(dir(fullfile(root,'*.prj')))
    proj = matlab.project.createProject(root);
    proj.Name = 'BuckConverter_12V_5V';
else
    proj = openProject(root);
end
cd(root);
run(fullfile(root,'scripts','build_buck_model.m'));
for d = {'scripts','models'}
    addFolderIncludingChildFiles(proj,d{1}); addPath(proj,d{1});
end
open_system('buck_converter');
