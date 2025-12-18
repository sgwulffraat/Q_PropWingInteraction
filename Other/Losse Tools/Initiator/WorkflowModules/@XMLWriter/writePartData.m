function writePartData(obj,h)
%WRITEPARTDATA Writes part data to XML

% get all part types and counts in xml
xmlPartCount = tixiGetNumberOfChilds(h,'//parts');
xmlAllPartTypes = cell(1,xmlPartCount);
for i = 1:xmlPartCount
    xmlAllPartTypes{i} = tixiGetChildNodeName(h,'//parts',i);
end

xmlPartTypes = unique(xmlAllPartTypes);
xmlTypeCount = length(xmlPartTypes);
xmlPartCounts = zeros(1,xmlTypeCount);
for i = 1:xmlTypeCount
    xmlPartCounts(i) = sum(ismember(xmlAllPartTypes,xmlPartTypes{i}));
end

% construct XPaths to parts in XML
xmlPartXPaths = cell(1,xmlPartCount);
i = 1;
for t = 1:xmlTypeCount
    for p = 1:xmlPartCounts(t)
        xmlPartXPaths{i} = strcat('//parts/',xmlPartTypes{t},'[',num2str(p),']');
        i = i + 1;
    end
end

% Get part names in XML
xmlPartNames = cell(1,xmlPartCount);
for i = 1:xmlPartCount;
    if tixiCheckElement(h,xmlPartXPaths{i})
        xmlPartNames{i} = tixiGetTextAttribute(h,xmlPartXPaths{i},'name');
    end
end

% check if number of parts in initiator are equal to the number in XML
partNames = fieldnames(obj.Aircraft.Parts);
fullPartNames = cellfun(@(P) obj.Aircraft.Parts.(P).Name,partNames,'UniformOutput',false);
partCount = length(partNames);

if partCount < xmlPartCount
    deletedPartsXPaths = fliplr(xmlPartXPaths(~ismember(xmlPartNames,fullPartNames)));
    for i = 1:length(deletedPartsXPaths)
        tixiRemoveElement(h,deletedPartsXPaths{i});
    end
end

if partCount > xmlPartCount
    % find which parts have been added
    missingParts = fullPartNames(~ismember(fullPartNames,xmlPartNames));
    for i = 1:length(missingParts)
        currentPart = obj.Aircraft.Parts.(removeSpaces(missingParts{i}));
        xmlPartNames = [xmlPartNames missingParts{i}];
        if isa(currentPart,'Wing') || isa(currentPart,'BoxWing')
            xmlType = 'wing';
        elseif isa(currentPart,'Fuselage');
            xmlType = 'fuselage';
        elseif isa(currentPart,'Engine');
            xmlType = 'engine';
        elseif isa(currentPart,'LandingGear');
            xmlType = 'landingGear';
        end
        if ismember(xmlType,xmlPartTypes)
            xmlCount = xmlPartCounts(ismember(xmlPartTypes,xmlType)) + 1;
            xmlPartCounts(ismember(xmlPartTypes,xmlType)) = xmlCount;
        else
            xmlPartTypes = [xmlPartTypes xmlType];
            xmlCount = 1;
            xmlPartCounts = [xmlPartCounts xmlCount];
        end
        % Create element
        tixiCreateElementAtIndex(h,'//parts',xmlType,xmlCount);
        
        % create xpath
        xmlPartXPaths = [xmlPartXPaths strcat('//parts/',xmlType,'[',num2str(xmlCount),']')];
    end
end

% write data to XML
for p = 1:partCount
    currentPart = obj.Aircraft.Parts.(partNames{p});
    partData = obj.createPartData(currentPart);
    if isa(currentPart,'BoxWing')
        partData.frontWing = obj.createPartData(currentPart.FrontWing);
        partData.rearWing = obj.createPartData(currentPart.RearWing);
    end
    currentXPath = xmlPartXPaths{ismember(xmlPartNames,currentPart.Name)};
    if isfield(partData,'name')
        tixiAddTextAttribute(h,currentXPath,'name',partData.name);
        partData = rmfield(partData,'name');
    end
    if isfield(partData,'type')
        tixiAddTextAttribute(h,currentXPath,'type',partData.type);
        partData = rmfield(partData,'type');
    end
    obj.fromStruct(h,currentXPath,partData,true);
end
end