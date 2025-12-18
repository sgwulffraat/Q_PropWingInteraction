function run(obj)
%RUN Run method of the ControlAllocation module


CruiseTrimPitchCA = obj.Controller.getSetting('CATrim_CruiseTrimPitchCA'); % Check if trim using CA method is necessary

if CruiseTrimPitchCA % if CA method has to be run to trim, then continue with function 'placeElevators'
    placeElevators(obj);
elseif ~CruiseTrimPitchCA
    hasPitchControl = false;
    hasRollControl = false;
    hasYawControl = false;

    %% Prepare Control properties on all wings
    AllWings = obj.Aircraft.findPart('AllWings');
    if (length(AllWings) == 1)
        if ~isa(AllWings,'BoxWing')
            AllWings.Controls = cell(1,length(AllWings.Sections)-1);
            for j = 1:length(AllWings.Controls)
                AllWings.Controls{j} = 'empty';
            end
        else
            [~,~,~,Components] = AllWings.getGeometry;
            for j = 1:length(Components)
                Components{j}.Controls = cell(1,length(Components{j}.Sections)-1);
                for k = 1:length(Components{j}.Controls)
                    Components{j}.Controls{k} = 'empty';
                end
            end
        end
    else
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
    end

    %% pitch control
    % prefer horizontal tail and canard
    HT = obj.Aircraft.findPart('HorizontalTail',true);
    CN = obj.Aircraft.findPart('Canard',true);
    if ~isempty(HT)
        for i = 1:length(HT)
            N = length(HT{i}.Sections) - 1;
            HT{i}.Controls = cellstr(repmat('elevator',N,1))';
        end
        hasPitchControl = true;
    end
    if ~isempty(CN) && ~hasPitchControl
        for i = 1:length(CN)
            N = length(CN{i}.Sections) - 1;
            CN{i}.Controls = cellstr(repmat('elevator',N,1))';
        end
        hasPitchControl = true;
    end

    % check for lifting fuselage
    FS = obj.Aircraft.findPart('Fuselage',true);
    if ~isempty(FS)
        for i = 1:length(FS)
            if strcmp(obj.Aircraft.Type,'BlendedWingBody')
                FS{i}.Controls = {'elevator'};
                FS{i}.Controls(2) = {obj.ModuleInput.FusElevatorHinge};
                FS{i}.Controls(3) = {obj.ModuleInput.FusElevatorSpan};
                hasPitchControl = true;
            end
        end
    end

    % check for box-wing

    % obj.Aircraft.Parts.MainWing.RearWing.Sections(3) = obj.Aircraft.Parts.MainWing.RearWing.Sections(2);
    % obj.Aircraft.Parts.MainWing.RearWing.SectionPositions = [ 0 0.9 1];
    % for i = 1:3
    %     obj.Aircraft.Parts.MainWing.RearWing.Sections(2).Position(i)=interp1([0,1],[obj.Aircraft.Parts.MainWing.RearWing.Sections(1).Position(i),obj.Aircraft.Parts.MainWing.RearWing.Sections(3).Position(i)],0.9,'Linear');
    % end
    % obj.Aircraft.Parts.MainWing.RearWing.Sections(2).Chord=interp1([0,1],[obj.Aircraft.Parts.MainWing.RearWing.Sections(1).Chord,obj.Aircraft.Parts.MainWing.RearWing.Sections(3).Chord],0.9,'Linear');
    % obj.Aircraft.Parts.MainWing.RearWing.Sections(2).Twist=interp1([0,1],[obj.Aircraft.Parts.MainWing.RearWing.Sections(1).Twist,obj.Aircraft.Parts.MainWing.RearWing.Sections(3).Twist],0.9,'Linear');

    if ~hasPitchControl
        BW = obj.Aircraft.findPart('BoxWing',true);
        if ~isempty(BW)
            for i = 1:length(BW)
                N = length(BW{i}.RearWing.Sections) - 1;
                BW{i}.RearWing.Controls = cellstr(repmat('elevator',N,1))';
                % Add front wing elevator, CNZ 23-7
                BW{i}.FrontWing.Controls = cellstr(repmat('elevator',N,1))';
                hasPitchControl = true;
            end
        end
    end

    % check for VTail
    if ~hasPitchControl && isfield(obj.Aircraft.ConfigurationParameters,'TailType')
        if strcmpi(obj.Aircraft.ConfigurationParameters.TailType,'vtail')
            VT = obj.Aircraft.findPart('VerticalTail',true);
            if ~isempty(VT)
                for i = 1:length(VT)
                    VT{i}.Controls = {'ruddervator'};
                    hasPitchControl = true;
                end
            end
        end
    end

    % use main wing
    if ~hasPitchControl
        if strcmp(obj.Aircraft.Type, 'DUUC') 
            obj.showMessage('The DUUC uses jet vanes');
        else
            MW = obj.Aircraft.findPart('MainWing',true);
            for i = 1:length(MW)
%                 N = length(MW{i}.Sections) - 1;
                N = length(MW{i}.Controls(2:end-1));
                MW{i}.Controls(2:end-1) = cellstr(repmat('elevator',N,1))';
            end
            hasPitchControl = true;
        end
    end
    %% roll control

    % use main wing
    MW = obj.Aircraft.findPart('MainWing',true);
    if isa(MW{1},'BoxWing')
        [~,~,~,Components] = MW{1}.getGeometry;
        MW = Components(1:2);
    end
    if ~isempty(MW)
%         for i = 1:length(MW)
%             % last section for roll control
%             N = length(MW{i}.Sections) - 1;
%             MW{i}.Controls{N} = 'aileron';
%         end
        hasRollControl = true;
    end

    %% yaw control

    % use vertical tail
    VT = obj.Aircraft.findPart('VerticalTail',true);
    if ~isempty(VT)
        for i = 1:length(VT)
            N = length(VT{i}.Sections) - 1;
            VT{i}.Controls = cellstr(repmat('rudder',N,1))';
        end
        hasYawControl = true;
    end

    % use winglets
    MW = obj.Aircraft.findPart('MainWing',true);

    if ~isempty(MW)
        if strcmp(obj.Aircraft.Type, 'DUUC') 
            obj.showMessage('The DUUC uses jet vanes');
        else
            for i = 1:length(MW)
                if ~isa(MW{i},'BoxWing') && MW{i}.Winglets && ~hasYawControl
                    Winglets = MW{i}.Winglet;
                    %             [~,~,~,Winglets] = MW{i}.getWingletGeometry;
                    for j = 1:length(Winglets)
                        Winglets(i).Controls{1} = 'rudder';
                    end
                    hasYawControl = true;
                end
            end
        end
    end

    %% Add flaps and slats to main wing
    HasFlaps = obj.Controller.getSetting('HasFlaps'); %Retrieve Flaps setting
    HasSlats = obj.Controller.getSetting('HasSlats'); %Retrieve Slats setting

    if HasFlaps && ~isa(MW{i},'BoxWing')
        for i = 1:length(MW)
            for N = 1:length(MW{i}.Sections)-1
                if strcmp(MW{i}.Controls{N},'aileron')
                    MW{i}.Controls{N} = 'aileron';
                else MW{i}.Controls{N} = 'flap';
                end
            end
        end
    end

    if HasSlats && ~isa(MW{i},'BoxWing')
        for i = 1:length(MW)
            for N = 1:length(MW{i}.Sections) - 1
                if strcmp(MW{i}.Controls{N},'aileron')
                    MW{i}.Controls{N} = 'aileron slat';
                elseif strcmp(MW{i}.Controls{N},'flap')
                    MW{i}.Controls{N} = 'flap slat';
                else MW{i}.Controls{N} = 'slat';
                end
            end
        end
    end

    %% final check
    if ~hasPitchControl
        obj.showMessage('Aircraft has no pitch control');
    end
    if ~hasRollControl
        obj.showMessage('Aircraft has no roll control');
    end
    if ~hasYawControl
        obj.showMessage('Aircraft has no yaw control');
    end

end
    
run@DesignModule(obj)

end
