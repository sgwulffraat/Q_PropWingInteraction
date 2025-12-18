function run(obj)
%RUN Run method of XMLWriter

%% Open XML file
h = tixiOpenDocument(obj.Controller.XMLFile);
tixiUsePrettyPrint(h,true);

%% Write aircraft data
if ~tixiCheckElement(h,'/initiator/aircraft/name')
    tixiAddTextElement(h,'/initiator/aircraft','name',obj.Aircraft.Name);
end
if ~tixiCheckElement(h,'/initiator/aircraft/type')
    tixiAddTextElement(h,'/initiator/aircraft','type',obj.Aircraft.Type);
end
if ~tixiCheckAttribute(h,'/initiator/aircraft/parts','mainPart')
    tixiAddTextAttribute(h,'/initiator/aircraft/parts','mainPart',obj.Aircraft.MainPart);
end

if ~isempty(fieldnames(obj.Aircraft.Reference))
    obj.fromStruct(h,'//aircraft/reference',obj.Aircraft.Reference,true);
end


%% Write performance parameters
parameterNames = fieldnames(obj.Aircraft.PerformanceParameters);
N = length(parameterNames);

parameterStruct.parameter = cell(1,N);
for i = 1:N
    parameterStruct.parameter{i}.name = parameterNames{i};
    parameterStruct.parameter{i}.value = obj.Aircraft.PerformanceParameters.(parameterNames{i});
end
obj.fromStruct(h,'/initiator/aircraft/performance',parameterStruct,true);

%% Write configuration parameters
parameterNames = fieldnames(obj.Aircraft.ConfigurationParameters);
N = length(parameterNames);

tixiRemoveElement(h,'/initiator/aircraft/configuration');
parameterStruct.parameter = cell(1,N);
for i = 1:N
    parameterStruct.parameter{i}.name = parameterNames{i};
    parameterStruct.parameter{i}.value = obj.Aircraft.ConfigurationParameters.(parameterNames{i});
end
tixiCreateElement(h,'/initiator/aircraft','configuration');
obj.fromStruct(h,'/initiator/aircraft/configuration',parameterStruct);

%% Write design point requirements
requirementNames = fieldnames(obj.Aircraft.Requirements);
N = length(requirementNames);

if tixiCheckElement(h,'/initiator/aircraft/designRequirements');
    tixiRemoveElement(h,'/initiator/aircraft/designRequirements');
end

requirementStruct.parameter = cell(1,N);
for i = 1:N
    requirementStruct.requirement{i}.name = requirementNames{i};
    requirementStruct.requirement{i}.value = obj.Aircraft.Requirements.(requirementNames{i});
end
tixiCreateElement(h,'/initiator/aircraft','designRequirements');
obj.fromStruct(h,'/initiator/aircraft/designRequirements',requirementStruct);

%% Write part data

obj.writePartData(h);

%% Write reference data
databaseHandle = obj.Controller.getModuleHandle('Database');

if obj.Controller.getSetting('WriteReferenceData')
    % Write reference aircraft, if not already present
    if ~tixiCheckElement(h,'/initiator/referenceData')
        tixiCreateElement(h,'/initiator','referenceData');
    end
    if ~tixiCheckElement(h,'/initiator/referenceData/aircraft[1]')
        for i = 1:length(databaseHandle.AircraftData)
            tixiCreateElementAtIndex(h,'/initiator/referenceData','aircraft',i);
            fields = fieldnames(databaseHandle.AircraftData(i));
            for f = 1:length(fields)
                if strcmp(fields{f},'Aircraft')
                    tixiAddTextElement(h,['/initiator/referenceData/aircraft[' num2str(i) ']'], ...
                        'name', databaseHandle.AircraftData(i).(fields{f}));
                else
                    tixiAddTextElement(h,['/initiator/referenceData/aircraft[' num2str(i) ']'], ...
                        fields{f}, num2str(databaseHandle.AircraftData(i).(fields{f})));
                end
            end
        end
    end
    
    % Write reference engines, if not already present
    if ~tixiCheckElement(h,'/initiator/referenceData/engine[1]')
        for i = 1:length(databaseHandle.EngineData)
            tixiCreateElementAtIndex(h,'/initiator/referenceData','engine',i);
            fields = fieldnames(databaseHandle.EngineData(i));
            for f = 1:length(fields)
                if strcmp(fields{f},'Engine')
                    tixiAddTextElement(h,['/initiator/referenceData/engine[' num2str(i) ']'], ...
                        'name', databaseHandle.EngineData(i).(fields{f}));
                else
                    tixiAddTextElement(h,['/initiator/referenceData/engine[' num2str(i) ']'], ...
                        fields{f}, num2str(databaseHandle.EngineData(i).(fields{f})));
                end
            end
        end
    end
end

%% Save & close
tixiSaveDocument(h,obj.Controller.XMLFile);
tixiCloseDocument(h);

run@WorkflowModule(obj);

end

