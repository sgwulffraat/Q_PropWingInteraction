function InputData = readInput(filename)
% Reads the specified input file for the generateDB function. The function
% returns a struct with the data from the input file.
% 
% Author: Arne Slingerland (2013)

%% Some values..

minRunCount = 50;               % Minimum required # of runs before Database can be (over)written.

%% Read XML input file to struct

h = tixiOpenDocument(filename);
InputData = XMLReader.toStruct(h, '/input');

allowableAcType = {'Conventional', 'BlendedWingBody', 'OvalBlendedWingBody',...
    'ThreeSurface', 'Canard', 'Prandtl'};
allowableSamplingMethods = {'lhs', 'mc', 'stratmc', 'lattice'};
allowableInputTypes = {'Requirement', 'ConfigurationParameter', 'PerformanceParameter'};

%% Check validity of input:

if ~isfield(InputData, 'aircraftType')
    error('Error: aircraftType needs to be specified')
end

if ~ismember(InputData.aircraftType, allowableAcType)
    error('Error: Unknown aircraftType');
end

if ~isfield(InputData, 'samplingOptions')
    error('Error: samplingOptions needs to be specified')
end

if isfield(InputData.samplingOptions, 'fullPayloadRangeCase')
    if ~islogical(InputData.samplingOptions.fullPayloadRangeCase)
        error('Error: fullPayloadRangeCase should be true/false')
    end
else
    InputData.samplingOptions.fullPayloadRangeCase = false; % Set to false if not specified
end

if (~isfield(InputData, 'variables') || ~isfield(InputData.variables, 'variable')) ...
        && ~InputData.samplingOptions.fullPayloadRangeCase
    error('Error: At least one variable needs to be specified (or set fullPayloadRangeCase to true)')
end

if ~isfield(InputData.samplingOptions, 'algorithm')
    error('Error: The sampling algorithm needs to be specified')
elseif ~ismember(InputData.samplingOptions.algorithm, allowableSamplingMethods)
    error('Error: Unknown Sampling algorithm')
end

if ~iscell(InputData.variables.variable)
    temp = InputData.variables.variable;
    InputData.variables = rmfield(InputData.variables, 'variable');
    InputData.variables.variable{1} = temp;
end

if ~isfield(InputData, 'fixedValues') || ~isfield(InputData.fixedValues, 'fixedValue')
    InputData.fixedValues.fixedValue = {};
elseif ~iscell(InputData.fixedValues.fixedValue)
    temp = InputData.fixedValues.fixedValue;
    InputData.fixedValues = rmfield(InputData.fixedValues, 'fixedValue');
    InputData.fixedValues.fixedValue{1} = temp;
end

% Check for duplicate names and invalid variable types
for i=1:length(InputData.variables.variable)
    for j=i+1:length(InputData.variables.variable)
        if strcmpi(InputData.variables.variable{i}.name, ...
                InputData.variables.variable{j}.name)
            error('Error: variables/fixedValues names need to be unique')
        end
    end
    for j=1:length(InputData.fixedValues.fixedValue)
        if strcmpi(InputData.fixedValues.fixedValue{j}.name, ...
                InputData.variables.variable{i}.name)
            error('Error: variables/fixedValues names need to be unique')
        end
    end
end

for i=1:length(InputData.variables.variable)
    varType = InputData.variables.variable{i}.type;
    if ~ismember(varType, allowableInputTypes)
        varName = InputData.variables.variable{i}.name;
        error('Error: Unknown Type for %s', varName)
    end
end

for i=1:length(InputData.fixedValues.fixedValue)
    varType = InputData.fixedValues.fixedValue{i}.type;
    if ~ismember(varType, allowableInputTypes)
        varName = InputData.fixedValues.fixedValue{i}.name;
        error('Error: Unknown Type for %s', varName)
    end
end

% Check the booleans, set to false if not specified

if ~isfield(InputData, 'writeDB')
    InputData.writeDB = false;              % Set to false if not specified
elseif ~islogical(InputData.writeDB)
    error('Error: writeDB should be true/false')
end

if ~isfield(InputData, 'runInitiator')
    InputData.runInitiator = false;         % Set to false if not specified
elseif ~islogical(InputData.runInitiator)
    error('Error: runInitiator should be true/false')
end

if ~isfield(InputData, 'writeReport')
    InputData.writeReport = false;          % Set to false if not specified
elseif ~islogical(InputData.writeReport)
    error('Error: writeReport should be true/false')
end

% Check if database can be written with current input:

% Can not write to database without running Initiator and generating data
if InputData.writeDB && ~InputData.runInitiator
    InputData.writeDB = false;
    warning('Can not write to DataBase without running the Initiator')
end

% Check if PayloadMass and Range are variables, in case WriteDB option is
% true. Give choice to proceed with running the Initiator as well.
if InputData.writeDB && (~InputData.samplingOptions.fullPayloadRangeCase)
    InputData.writeDB = false;
    str = input('Cannot write to Database with fullPayloadRangeCase set to false. \nDo you want to proceed with running the Initiator? [Y/N]:', 's');
    if isempty(str) || ~strcmpi(str, 'Y')
        InputData.runInitiator = false;
    end
end

if InputData.writeDB && (InputData.samplingOptions.sampleCount < minRunCount)
    InputData.writeDB = false;
    messStr = ['Cannot write to Database with less than ' num2str(minRunCount) ' runs.\nDo you want to proceed with running the Initiator? [Y/N]:'];
    str = input(messStr, 's');
    if isempty(str) || ~strcmpi(str, 'Y')
        InputData.runInitiator = false;
    end
end

%% Restructure Data


for i=1:length(InputData.variables.variable)
    varName = InputData.variables.variable{i}.name;
    varMin  = InputData.variables.variable{i}.min;
    varMax  = InputData.variables.variable{i}.max;
    varType = InputData.variables.variable{i}.type;
    InputData.Variables.(varName).min = varMin;
    InputData.Variables.(varName).max = varMax;
    InputData.Variables.(varName).type = varType;
end

if InputData.samplingOptions.fullPayloadRangeCase
    if ~isfield(InputData.Variables, 'Range')
        InputData.Variables.Range.min = 0;
        InputData.Variables.Range.max = 0;
        InputData.Variables.Range.type = 'Requirement';
    end
    if ~isfield(InputData.Variables, 'PayloadMass')
        InputData.Variables.PayloadMass.min = 0;
        InputData.Variables.PayloadMass.max = 0;
        InputData.Variables.PayloadMass.type = 'Requirement';
    end
end

InputData.FixedValues = struct;
for i=1:length(InputData.fixedValues.fixedValue)
    varName = InputData.fixedValues.fixedValue{i}.name;
    varValue  = InputData.fixedValues.fixedValue{i}.value;
    varType = InputData.fixedValues.fixedValue{i}.type;
    InputData.FixedValues.(varName).value = varValue;
    InputData.FixedValues.(varName).type = varType;
end

InputData = rmfield(InputData, 'variables');
InputData = rmfield(InputData, 'fixedValues');

end