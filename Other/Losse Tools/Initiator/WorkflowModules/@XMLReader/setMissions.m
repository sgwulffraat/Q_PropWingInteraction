function paxNumber = setMissions(obj,Missions)

nM = length(Missions.mission);
paxNumber = 0;

if nM==1
    % If there is only 1 mission, there is no cell array
    m = Missions.mission;
    Missions = rmfield(Missions,'mission');
    Missions.mission{1} = m;
end

%% Load missions

for i = 1:nM
    M = Missions.mission{i};
    if isfield(M, 'requirement')
        requirements = [M.requirement{:}];
        for j = 1:length(requirements)
            M.(requirements(j).name) = requirements(j).value;
        end
    end
    missionFieldNames = fieldnames(M);
    
    % Check maximum number of passengers
    for j = 1:length(missionFieldNames)
        if strcmp(missionFieldNames{j},'Pax')
            paxNumber = max(paxNumber,M.Pax);
        end
    end
    
    % Set mission name
    if isfield(M, 'Name') || (isfield(M, 'attributes') && isfield(M.attributes, 'name'))
        if isfield(M, 'attributes') && isfield(M.attributes, 'name')
            obj.Aircraft.MissionRequirements.Mission{i}.Name = M.attributes.name;
        elseif isfield(M, 'Name')
            obj.Aircraft.MissionRequirements.Mission{i}.Name = M.Name;
        end
        % Check uniqueness mission names
        for j=1:(i-1)
            if strcmp(obj.Aircraft.MissionRequirements.Mission{i}.Name, ...
                      obj.Aircraft.MissionRequirements.Mission{j}.Name)
                error('Mission names need to be unique')
            end
        end
    else
        error('Mission #%d needs a name', i)
    end

    % Copy mission requirements
    for j=1:length(missionFieldNames)
        if ~strcmp(missionFieldNames{j}, 'requirement') && ~strcmp(missionFieldNames{j}, 'attributes')
            obj.Aircraft.MissionRequirements.Mission{i}.(missionFieldNames{j}) = M.(missionFieldNames{j});
        end
    end
end

if paxNumber == 0
    error('Number of passengers not defined!'); 
end

%% Default mission

if isfield(Missions, 'attributes') && isfield(Missions.attributes,'default') 
    obj.Aircraft.MissionRequirements.DefaultMissionName = Missions.attributes.default;
elseif isfield(Missions, 'defaultMission')
    obj.Aircraft.MissionRequirements.DefaultMissionName = Missions.defaultMission;
else
    error('Please specify a default mission')
end 


% Find default mission in existing list
for i=1:nM
    if strcmp(obj.Aircraft.MissionRequirements.DefaultMissionName, ...
              obj.Aircraft.MissionRequirements.Mission{i}.Name)
        DefaultMissionNo = i;
        obj.Aircraft.MissionRequirements.DefaultMissionNo = DefaultMissionNo;
    end
end

if ~isfield(obj.Aircraft.MissionRequirements, 'DefaultMissionNo')
    error('Default mission does not match any of the defined missions.')
end

% Make copy of default mission
obj.Aircraft.Requirements = obj.Aircraft.MissionRequirements.Mission{DefaultMissionNo};
if isfield(obj.Aircraft.Requirements, 'Name')
    obj.Aircraft.Requirements = rmfield(obj.Aircraft.Requirements, 'Name');
end
if isfield(obj.Aircraft.Requirements, 'PayloadMass')
    obj.Aircraft.Requirements = rmfield(obj.Aircraft.Requirements, 'PayloadMass');
end

 
%% Check secondary missions requirements

falseRequirement = false;
for i=1:nM
    if i~=DefaultMissionNo && falseRequirement == 0
        reqs = fieldnames(obj.Aircraft.MissionRequirements.Mission{i});
        for j=1:length(reqs)
            if ~ismember(reqs(j),{'Name','Range','PayloadMass','Pax','CargoMass','CruiseMach','CruiseSpeed','Altitude'})
                falseRequirement = true;
            end
        end
    end
end

if falseRequirement
    warning('Alternative mission can only have Range/Payload requirements, other requirements are ignored')
end

end