function run(obj)
%RUN Runs BatchMode

% Suppress plot display of plottool
PlotModule = obj.Controller.getModuleHandle('PlotTool');
PlotModule.WriteToFile = true;
PlotModule.WriteToScreen = false;

h = tixiOpenDocument(obj.Controller.XMLFile);
if tixiCheckElement(h,'//runList')
    % Get run list and convert to cell array
    input = tixiGetTextElement(h,'//runList');
else
    disp('No runList found in XML file!');
end

tixiCloseDocument(h);

ind = [0 strfind(input,',') length(input)+1];
n = length(ind)-1;
runList = cell(1,n);
for i = 1:n
    runList{i} = strtrim(input(ind(i)+1:ind(i+1)-1));
end

% Run modules
for i = 1:length(runList)
    obj.Controller.runModule(runList{i});
end

end


