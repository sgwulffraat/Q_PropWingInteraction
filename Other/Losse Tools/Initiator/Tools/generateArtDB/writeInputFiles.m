function FileList = writeInputFiles(SamplingPoints, Variables, FixedVals, acType)
% Function to write a number of input files for the Initiator, for sample
% points generated using a sampling method. 
% 
% Author: Arne Slingerland (2013)

noFiles = length(SamplingPoints);       % Number of files

if isfield(Variables, 'EngineCount')
    EngineCount = zeros(noFiles,1);
    for i=1:noFiles
        EngineCount(i) = SamplingPoints{i}.EngineCount;
        SamplingPoints{i} = rmfield(SamplingPoints{i}, 'EngineCount');
    end   
    Variables = rmfield(Variables, 'EngineCount');
elseif isfield(FixedVals, 'EngineCount')
    EngineCount = ones(noFiles,1) * FixedVals.EngineCount;
    FixedVals = rmfield(FixedVals, 'EngineCount');
end

VarNames = fieldnames(Variables);       % Names of variables
FvalNames = fieldnames(FixedVals);      % Names of fixed values

noVars = length(VarNames);              % Number of variables
noFvals = length(FvalNames);            % Number of fixed values

% Select base file to be used as the basis for new input files
baseFileName = ['base' acType '.xml'];
baseFileDir  = 'Tools\GenerateArtDB\BaseFiles\';
baseFile     = [baseFileDir baseFileName];

% Make copies of the basefile to the working directory, one for each sample
% site.
FileList = cell(noFiles,1);
for i=1:noFiles
    fileName = ['Input-' acType '-' num2str(i) '.xml'];
    FileList{i} = fileName;
    copyfile(baseFile, fileName);
end

% 
h = tixiOpenDocument(fileName);
requirements  = XMLReader.toStruct(h, '//missions/mission');
configuration = XMLReader.toStruct(h, '//configuration');
performance   = XMLReader.toStruct(h, '//performance');
aircraftparts = XMLReader.toStruct(h, '//parts');

baseEngineCount = length(aircraftparts.engine);



% Write Fixed Values to structs
for i=1:noFvals
    name  = FvalNames{i};
    value = FixedVals.(name).value;
    type  = FixedVals.(name).type;
    switch type
        case 'Requirement'
            requirements = writeValsToStruct(requirements, name, value);
        case 'ConfigurationParameter'
            configuration = writeValsToStruct(configuration, name, value);
        case 'PerformanceParameter'
            performance = writeValsToStruct(performance, name, value);
        otherwise
            error('Error: Unknown Type for %s', FvalNames{i})
    end
end

% Write Variables to structs
[reqList, configList, perfList] = deal(cell(noFiles,1));
[reqList{:}]    = deal(requirements);
[configList{:}] = deal(configuration);
[perfList{:}]   = deal(performance);
for i=1:noVars
    name = VarNames{i};
    type = Variables.(name).type;
    
    valList = zeros(noFiles,1);    
    for j=1:noFiles
        valList(j) = SamplingPoints{j}.(name);
    end
    
    switch type
        case 'Requirement'
            reqList = writeValsToStruct(reqList, name, valList);
        case 'ConfigurationParameter'
            configList = writeValsToStruct(configList, name, valList);
        case 'PerformanceParameter'
            perfList = writeValsToStruct(perfList, name, valList);
        otherwise
            error('Error: Unknown Type for %s', VarNames{i}) 
    end
end

% Write the .XML files
for i=1:noFiles

    h = tixiOpenDocument(FileList{i});
    [~,name,~] = fileparts(FileList{i});

    % Remove existing elements    
    tixiRemoveElement(h, '//missions'); 
    tixiRemoveElement(h, '//configuration');
    tixiRemoveElement(h, '//performance');
    tixiRemoveElement(h, '//aircraft/name');

    % Make new elements, to replace the removed ones
    tixiCreateElement(h, '//aircraft', 'missions'); 
    tixiCreateElement(h, '//missions', 'mission');
    tixiCreateElement(h, '//aircraft', 'configuration');     
    tixiCreateElement(h, '//aircraft', 'performance');
    
    tixiAddTextAttribute(h, '//missions', 'default', 'primary');
    tixiAddTextAttribute(h, '//mission', 'name', 'primary');
    tixiAddTextElement(h, '//aircraft', 'name', name);
    
    % Write values to file
    XMLWriter.fromStruct(h, '//mission', reqList{i});
    XMLWriter.fromStruct(h, '//configuration', configList{i});
    XMLWriter.fromStruct(h, '//performance', perfList{i});
    
    % Add engines to basefile in case # of engines doesn't match
    if exist('EngineCount', 'var') && EngineCount(i) ~= baseEngineCount
        enginetype = tixiGetTextAttribute(h, '//parts/engine[1]', 'type');
        for j=(baseEngineCount+1):EngineCount
            path = ['//parts/engine[' num2str(j) ']'];
            enginename = ['engine-' num2str(j)];
            tixiCreateElement(h, '//parts', 'engine');     
            XMLWriter.fromStruct(h, path, aircraftparts.engine{1});
            tixiAddTextAttribute(h, path, 'name', enginename);
            tixiAddTextAttribute(h, path, 'type', enginetype);
        end
    end
    
    tixiSaveDocument(h, FileList{i});
    tixiCloseDocument(h);
end

end

function outStruct = writeValsToStruct(inStruct, varName, val)
% Description goes here.....

if iscell(inStruct)    
    parType = fieldnames(inStruct{1});
    parType = parType{1};
    
    % Find place in existing struct
    for i=1:length(inStruct{1}.(parType))
        if strcmp(varName, inStruct{1}.(parType){i}.name)
            index = i;
            break
        end
    end
    
    % In case the variable didn't exist in struct
    if ~exist('index', 'var')
        index = i+1;
    end
    
    % Write values to array
    for i=1:length(inStruct)
        inStruct{i}.(parType){index}.name  = varName;
        inStruct{i}.(parType){index}.value = val(i);
    end
    
else
    parType = fieldnames(inStruct);
    parType = parType{1};
    valSet = false;
    
    % Replace value in struct
    for i=1:length(inStruct.(parType))
       if strcmp(varName, inStruct.(parType){i}.name)
           inStruct.(parType){i}.value = val;
           valSet = true;
           break
       end
    end
    
    % If variable didn't exist in struct, add to end
    if ~valSet
        inStruct.(parType){i+1}.name = varName;
        inStruct.(parType){i+1}.value = val;
    end
end

outStruct = inStruct;

end