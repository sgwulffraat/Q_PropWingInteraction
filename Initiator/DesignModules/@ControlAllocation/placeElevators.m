function placeElevators(obj)

hasPitchControl = false;

%% Prepare Control properties on all wings
AllWings = obj.Aircraft.findPart('AllWings');
for i = 1:length(AllWings)
    if ~isa(AllWings{i},'BoxWing')
        AllWings{i}.Controls = cell(1,length(AllWings{i}.Sections)-1);
        for j = 1:length(AllWings{i}.Controls)
            AllWings{i}.Controls{j} = 'empty';
        end
    else
        [~,~,~,Components] = AllWings{i}.getGeometry;
        for j = 1:length(Components)
            Components{j}.Controls = cell(1,length(Components{j}.Sections)-1);
            for k = 1:length(Components{j}.Controls)
                Components{j}.Controls{k} = 'empty';
            end
        end
    end
end

%% pitch control
elevCount = 0; 
minWidthElev = obj.Controller.getSetting('CATrim_minWidthElev');
% prefer horizontal tail and canard
HT = obj.Aircraft.findPart('HorizontalTail',true);
CN = obj.Aircraft.findPart('Canard',true);

if ~isempty(HT)
    for i = 1:length(HT)
        N = length(HT{i}.Sections) - 1;
        elevCount = elevCount+1;
        HT{i}.Controls = cellstr(repmat(strcat('elevator',num2str(elevCount)),N,1))';
    end
    hasPitchControl = true;
end
if ~isempty(CN)
    for i = 1:length(CN)
        N = length(CN{i}.Sections) - 1;
        elevCount = elevCount+1;
        CN{i}.Controls = cellstr(repmat(strcat('elevator',num2str(elevCount)),N,1))';
    end
    hasPitchControl = true;
end

% check for lifting fuselage
FS = obj.Aircraft.findPart('Fuselage',true);
if ~isempty(FS)
    for i = 1:length(FS)
        if strcmp(obj.Aircraft.Type,'OvalBlendedWingBody')
            elevCount = elevCount+1;
            FS{i}.Controls = {strcat('elevator',num2str(elevCount))};
            hasPitchControl = true;
        end
    end
end

% check for box-wing
BW = obj.Aircraft.findPart('BoxWing',true);
if ~isempty(BW)
    elevPositBW_RW = obj.Controller.getSetting('CATrim_elevPositBW_RW');
    elevPositBW_FW = obj.Controller.getSetting('CATrim_elevPositBW_FW');
    for i = 1:length(BW)
        BW_RW = BW{i}.RearWing;
        addSectionsOnWingStartEndArray(obj, BW_RW, elevPositBW_RW); % run this function to create additional sections for the elevators, also input BW, to make sure the correct BW is analyzed
        % only add controls starting from startSpanElev_RW and _FW and
        % until endSpanElev_RW and _FW not on all sections!
        BW{i}.RearWing.Controls(1:length(BW{i}.RearWing.Tapers)) = cellstr('empty'); % first have all sections declared with NO CS
        for elevSets = 1:size(elevPositBW_RW,1)
            startSpanElev_RW = elevPositBW_RW(elevSets,1);
            endSpanElev_RW = elevPositBW_RW(elevSets,2);
            origSpanPosidxStart_RW = find(BW{i}.RearWing.SectionPositions >= startSpanElev_RW, 1, 'first'); % find the sections within the region where elevators need to be created
            origSpanPosidxEnd_RW = find(BW{i}.RearWing.SectionPositions <= endSpanElev_RW, 1, 'last' );
            for N = origSpanPosidxStart_RW:(origSpanPosidxEnd_RW-1);
                if roundn(BW{i}.RearWing.SectionPositions(N+1)-BW{i}.RearWing.SectionPositions(N),-1) < minWidthElev
                    fprintf(2,'Section between %1.2f and %1.2f is too small to place an elevator\n This elevator is neglected    \n',BW{i}.RearWing.SectionPositions(N), BW{i}.RearWing.SectionPositions(N+1))
                else
                    elevCount = elevCount+1;
                    BW{i}.RearWing.Controls(N) = cellstr(strcat('elevator',num2str(elevCount)))';
                    hasPitchControl = true;
                end
            end
        end
        
        % do the same for the FrontWing
        BW_FW = BW{i}.FrontWing;
        addSectionsOnWingStartEndArray(obj, BW_FW, elevPositBW_FW); % run this function to create additional sections for the elevators, also input MW, to make sure the correct MW is analyzed
        % only add controls starting from startSpanElev_RW and _FW and
        % until endSpanElev_RW and _FW not on all sections!
        BW{i}.FrontWing.Controls(1:length(BW{i}.FrontWing.Tapers)) = cellstr('empty'); % first have all sections declared with NO CS
        for elevSets = 1:size(elevPositBW_FW,1)
            startSpanElev_FW = elevPositBW_FW(elevSets,1);
            endSpanElev_FW = elevPositBW_FW(elevSets,2);
            origSpanPosidxStart_FW = find(BW{i}.FrontWing.SectionPositions >= startSpanElev_FW, 1, 'first' ); % reset this value, as new SectionPositions have been created
            origSpanPosidxEnd_FW = find(BW{i}.FrontWing.SectionPositions <= endSpanElev_FW, 1, 'last' );
            for N = origSpanPosidxStart_FW:(origSpanPosidxEnd_FW-1);
                if roundn(BW{i}.FrontWing.SectionPositions(N+1)-BW{i}.FrontWing.SectionPositions(N),-1) < minWidthElev % rounding is done, to make sure floating numbers are taken to right exact number
                    fprintf(2,'Section between %1.2f and %1.2f is too small to place an elevator\n This elevator is neglected    \n',BW{i}.FrontWing.SectionPositions(N), BW{i}.FrontWing.SectionPositions(N+1))
                else
                    elevCount = elevCount+1;
                    BW{i}.FrontWing.Controls(N) = cellstr(strcat('elevator',num2str(elevCount)))';
                    hasPitchControl = true;
                end
            end
        end
    end
end

% check for VTail
if isfield(obj.Aircraft.ConfigurationParameters,'TailType');
    if strcmpi(obj.Aircraft.ConfigurationParameters.TailType,'vtail')
        VT = obj.Aircraft.findPart('VerticalTail',true);
        if ~isempty(VT)
            for i = 1:length(VT)
                elevCount = elevCount+1;
                VT{i}.Controls = {'ruddervator'};
                hasPitchControl = true;
            end
        end
    end
end

% use main wing
MW = obj.Aircraft.findPart('MainWing',true);
if isempty(BW)
    elevPositMW = obj.Controller.getSetting('CATrim_elevPositMW');
    for i = 1:length(MW)
        addSectionsOnWingStartEndArray(obj, MW{i}, elevPositMW); % run this function to create additional sections for the elevators, also input MW, to make sure the correct MW is analyzed
        % only add controls starting from startSpanElev_RW and _FW and
        % until endSpanElev_RW and _FW not on all sections!
        MW{i}.Controls(1:length(MW{i}.Tapers)) = cellstr('empty'); % first have all sections declared with NO CS
        for elevSets = 1:size(elevPositMW,1)
            startSpanElev_MW = elevPositMW(elevSets,1);
            endSpanElev_MW = elevPositMW(elevSets,2); 
            origSpanPosidxStart = find(MW{i}.SectionPositions >= startSpanElev_MW, 1, 'first' ); % reset this value, as new SectionPositions have been created
            origSpanPosidxEnd = find(MW{i}.SectionPositions <= endSpanElev_MW, 1, 'last' );
            for N = origSpanPosidxStart:(origSpanPosidxEnd-1);
                if roundn(MW{i}.SectionPositions(N+1)-MW{i}.SectionPositions(N),-1) < minWidthElev
                    fprintf(2,'Section between %1.2f and %1.2f is too small to place an elevator\n This elevator is neglected    \n',MW{i}.SectionPositions(N), MW{i}.SectionPositions(N+1))
                else
                    elevCount = elevCount+1;
                    MW{i}.Controls(N) = cellstr(strcat('elevator',num2str(elevCount)))';
                    hasPitchControl = true;
                end
            end
        end
    end
end
    
obj.Results.elevCount = elevCount;

%% final check

if ~hasPitchControl
    obj.showMessage('Aircraft has no pitch control');
end
end