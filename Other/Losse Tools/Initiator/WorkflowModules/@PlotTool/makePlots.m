function makePlots(obj,moduleName)
%MAKEPLOT Plots the result from a specific module
v = ver;
if any(strcmp('Parallel Computing Toolbox', {v.Name})) && ~isempty(getCurrentTask())
    return;
end

slash = filesep;
dirName = ['.plots' slash moduleName];

if exist(dirName,'dir');
    listing = dir(dirName);
    for i = 1:length(listing)
        if ~listing(i).isdir && isempty(regexp(listing(i).name,'^\.', 'once'))
            try
                h = hgload([dirName slash listing(i).name]);
                [~,name] = fileparts(listing(i).name);
                set(h,'Name',name);
                if obj.WriteToScreen
                    set(h,'Visible','on');
                end
                if obj.WriteToFile
                    if ~exist('Plots','dir')
                        mkdir('Plots');
                    end
                    cd Plots
                    print(h,name,strcat('-d',obj.FileFormat));
                    cd ..
                end
            end
        end
    end
end
end

