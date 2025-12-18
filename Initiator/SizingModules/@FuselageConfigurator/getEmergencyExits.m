function [ EmergencyExits, Type3, Regulation] = getEmergencyExits(obj, Cabin,HighDensPax )
% Emergency exit fitting according to FAR-25 and CS-25 regulations as per
% 11-12-2015
% Written by: Martijn Roelofs & Roderick Moerland
% Last modified by: JYB
% Last modified date: 09/2016.

Pax = HighDensPax;

h = tixiOpenDocument(fullfile('Settings', 'exits.xml'));
AllExits = XMLReader.toStruct(h,'/exits');
AllExits = AllExits.exit;
h = tixiOpenDocument(fullfile('Settings','regulations.xml'));
AllRegulations = XMLReader.toStruct(h,'/regulations');
AllRegulations = AllRegulations.regulation;
tixiCloseAllDocuments

PaxExits = zeros(1, length(AllExits));
for i = 1:length(AllExits)
    PaxExits(i) = AllExits{i}.Pax;
end
for i = 1:length(AllRegulations)
    if strcmpi(AllRegulations{i}.name,'adjacent_exit_distance')
        Regulation = AllRegulations{i}.value;
    end
end

Type3 = AllExits{PaxExits == 35};

%% Find required number of exits
while true
    EmergencyExits = {};
    RemainingPax = Pax;
    if Pax > 9
        % No Type IV allowed if pax > 9
        AllExits = AllExits(PaxExits > 9);
        PaxExits = PaxExits(PaxExits > 9);
    else
        % One Type IV is sufficient
        EmergencyExits = AllExits(PaxExits == 9);
        break;
    end
    UsableExits = AllExits;
    UsablePaxExits = PaxExits;

    if Pax >= 10 && Pax <= 19
        % At least one Type III or larger, so one Type III is sufficient
        EmergencyExits = AllExits(PaxExits == 35);
        break
    end
    if Pax >= 20 && Pax <= 40
        % Take two exits, one of which is Type II or larger
        % This means a Type II and a Type III
        EmergencyExits = UsableExits(PaxExits <= 40);
        break
    end

    if Pax >= 41 % && Pax <= 110

        % If pax smaller than 110:
        % Minimum two exits
        % At least one Type I or larger
        % If pax larger than 110:
        % At least two Type I or larger

        % For both cases (Constraint 5):
        % If any exit Type C or larger, then another Type C or larger

        UsableExits = AllExits(PaxExits >= 45);
        UsablePaxExits = PaxExits(PaxExits >= 45);

        % Fit at least one Type I or larger
        [EmergencyExits, RemainingPax] = FitExit(EmergencyExits, RemainingPax, UsablePaxExits, UsableExits);

        if EmergencyExits{1}.Pax >= 55 % Constraint 5
            % Also (implicitly through FitExit logic), pax > 110 always
            % triggers constraint 5

            UsableExits = AllExits(PaxExits >= 55);
            UsablePaxExits = PaxExits(PaxExits >= 55);
            % Make sure second Type C or larger
            [EmergencyExits, RemainingPax] = FitExit(EmergencyExits, RemainingPax, UsablePaxExits, UsableExits);

            % RemainingPax should now always be smaller than or equal to 0 if
            % pax is <= 110, otherwise, add more exits
            if Pax > 110
                UsableExits = AllExits;
                UsablePaxExits = PaxExits;
                while RemainingPax > 0
                    [EmergencyExits, RemainingPax] = FitExit(EmergencyExits, RemainingPax, UsablePaxExits, UsableExits);
                end
            end
        else % Pax <= 110 and Type I already present

            % Add Type III
            EmergencyExits{end+1} = AllExits{PaxExits == 35};
            break
            % RemainingPax should now always be smaller than 0 and two exits
            % are present
        end
    end
    break
end

%% Convert to metric units
for i = 1:length(EmergencyExits)
    EmergencyExits{i}.Width = in2m(EmergencyExits{i}.Width);
    EmergencyExits{i}.Height = in2m(EmergencyExits{i}.Height);
end
Type3.Width = in2m(Type3.Width);
Type3.Height = in2m(Type3.Height);

if numel(EmergencyExits) == 0
    error('Could not fit any emergency exits! (Possibly not specified absolute pax per class?)')
end

%% List exits in longitudinal order
% Basically change the order to distribute the different exit sizes properly.
list = { 1,...
       [1 2],...
      [1 3 2],...
     [1 3 4 2],...
    [1 4 3 5 2],...
   [1 6 4 3 5 2],...
  [1 6 4 3 5 7 2],...
 [1 6 4 8 3 5 7 2],...
[1 6 4 8 3 5 7 9 2]};

order = list{length(EmergencyExits)};
EmergencyExits = EmergencyExits(order);

end

function [EmergencyExits, RemainingPax] = FitExit(EmergencyExits, RemainingPax, PaxExits, AllExits)
%% Fits exit door with maximum pax capacity to reduce the remaining pax as quickly as possible
%  If the remaining pax is smaller than the least capacity door, this door
%  is fitted
    if RemainingPax < min(PaxExits)
        k = min(PaxExits);
    %else reduce as quickly as possible -> i.e. type A (to do -> initial selection based on estimated length and number of pax -> may result in e.g. two type I)    
    elseif RemainingPax > max(PaxExits)
        k = max(PaxExits);
    else %try the one that can accomodate the remaining pax
        k = min(PaxExits(PaxExits >= RemainingPax));
    end
    i = PaxExits == k;
    
    EmergencyExits{end+1} = AllExits{i};
    
    RemainingPax = RemainingPax - k;
end
