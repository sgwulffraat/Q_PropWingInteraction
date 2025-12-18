function makeEPS(obj,moduleName)
%MAKEEPS Writes EPS for reporting tool, method of ReportWriter

slash = filesep;
dirName = ['.plots' slash moduleName];
startDir = pwd;
if exist(dirName,'dir');
    listing = dir(dirName);
    for i = 1:length(listing)
        if ~listing(i).isdir && isempty(regexp(listing(i).name,'^\.', 'once'))
            try
                h = hgload([dirName slash listing(i).name]);
                pos = get(h,'Position');
                figureWidth = 8; % inches
                figureHeight = figureWidth * (pos(4)/pos(3));
                set(h,'PaperPositionMode','manual','PaperUnits','inches',...
                    'PaperPosition',[0 0 figureWidth figureHeight]);
                [~,name] = fileparts(listing(i).name);
                set(h,'Name',name);
                cd Reports
                cd(obj.FileName);
                print(h,removeSpaces(name),'-depsc2');
                cd ..
                cd ..
            end
        end
    end
end
cd(startDir);

end