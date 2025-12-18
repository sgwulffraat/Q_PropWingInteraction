function [tab,S,L] = tab_TLR(TabGroup)
% Create top-level requirements tab

tab = uitab(TabGroup,'Title','Top-level requirements');
tab.Tag = 'Top-level Requirements tab';
tab.UserData = 1;
S = @SelectTab;
L = @LeaveTab;

    function SelectTab()
    end
	function LeaveTab()
    end

%% Alignment coordinates
topAlign = 0.87;
halfAlign = 0.53;

%% Base objects

label = uicontrol(tab,'Style','Text');
label.Units = 'Normalized';
label.HorizontalAlignment = 'right';

field = uicontrol(tab,'Style','Edit');
field.Units = 'Normalized';

pop = uicontrol(tab,'Style','popupmenu');
pop.Units = 'Normalized';

push = uicontrol(tab,'Style','pushbutton');
push.Units = 'Normalized';
push.Position = [halfAlign, topAlign, (0.99-halfAlign)/3, 0.1];
push.FontSize = 10;
push.FontWeight = 'bold';

%% Aircraft name

nameAlign = 0.13;

AClbl = copyobj(label,tab);
AClbl.String = 'Aircraft name:';
AClbl.Position = [0 topAlign nameAlign-0.02 0.07];
AClbl.FontWeight = 'bold';
AClbl.FontSize = 10;

ACfield = copyobj(field,tab);
ACfield.Position = [nameAlign, topAlign+0.025, halfAlign-nameAlign-0.02, 0.045];
ACfield.Tag = 'name';
ACfield.FontWeight = 'bold';
ACfield.FontSize = 10;

Deslbl = copyobj(label,tab);
Deslbl.String = 'Description:';
Deslbl.Position = [0 topAlign-0.05 nameAlign-0.02 0.07];
Deslbl.FontWeight = 'bold';
Deslbl.FontSize = 10;

Desfield = copyobj(field,tab);
Desfield.Position = [nameAlign, topAlign-0.05+0.025, halfAlign-nameAlign-0.02, 0.045];


%% Primary mission panel

PMbox = uipanel(tab);
PMbox.Title = 'Primary mission requirements';
PMbox.FontSize = 10;
PMbox.Position = [0.01 0.01 halfAlign-0.03 0.8];
PMalign = 0.35;

labelNames = {'Mission name','Passengers','Payload','Cruise Mach number','Altitude','Range','Take-off distance','Landing distance','Number of flights','Loiter time','Divergence range','Time to climb','Airworthiness regulations','Airport classification'};
nL = length(labelNames);
PMdistr = flip(linspace(0.01,0.9,nL));
for i = 1:nL
    Labels(i,1) = copyobj(label,PMbox);
    Labels(i).Position = [0.01 PMdistr(i) PMalign 0.07];
    Labels(i).String = [labelNames{i} ':'];
end

tagNames = {'mission name','Pax','PayloadMass','CruiseMach','Altitude','Range','TakeOffDistance','LandingDistance','NumberOfFlights','LoiterTime','DivRange','TimeToClimb','AltitudeToClimb','AirworthinessRegulations','AirportClassification'};
for i = 1:nL-3
    Fields(i,1) = copyobj(field,PMbox);
    Fields(i).Position = [PMalign+0.05 PMdistr(i)+0.03 0.9-PMalign 0.05];
    Fields(i).Tag = tagNames{i};
end

% Time-to-climb
Fields(12) = copyobj(field,PMbox);
Fields(12).Position = [PMalign+0.05 PMdistr(12)+0.03 0.27 0.05];
Fields(12).Tag = tagNames{12};

Fields(13) = copyobj(field,PMbox);
Fields(13).Position = Fields(12).Position;
Fields(13).Position(1) = Fields(12).Position(1)+Fields(12).Position(3)+0.01;
Fields(13).Tag = tagNames{13};

% Pop-up / drop-down menus
Fields(14) = copyobj(pop,PMbox);
Fields(14).Position = [PMalign+0.05 PMdistr(13)+0.03 0.9-PMalign 0.05];
Fields(14).String = {'FAR-23 (CS-23)','FAR-25 (CS-25)'};

Fields(15) = copyobj(pop,PMbox);
Fields(15).Position = [PMalign+0.05 PMdistr(14)+0.03 0.9-PMalign 0.05];
Fields(15).String = {'FAA-I / ICAO-A: 15 m','FAA-II / ICAO-B: 24 m', ...
                     'FAA-III / ICAO-C: 36 m','FAA-IV / ICAO-D: 52 m', ...
                     'FAA-V / ICAO-E: 65 m','FAA-VI / ICAO-F: 80 m'};

% Mouse-over notifications
Fields(1).TooltipString = 'Name for this mission';
Fields(2).TooltipString = 'Number of passengers';
Fields(3).TooltipString = 'Amount of total payload (kg)';
Fields(4).TooltipString = 'Mach number during cruise flight';
Fields(5).TooltipString = 'Altitude (median) during cruise flight (m)';
Fields(6).TooltipString = 'Flight distance covered from take-off to landing (km)';
Fields(7).TooltipString = 'Balanced field length for take-off (m)';
Fields(8).TooltipString = 'Field length for landing (m)';
Fields(9).TooltipString = 'Number of cycles during the lifetime of the aircraft';
Fields(10).TooltipString = 'Time spend at loiter altitude (min)';
Fields(11).TooltipString = 'Distance covered in divergence to other airport (km)';
Fields(12).TooltipString = 'Time spend climbing to altitude (min)';
Fields(13).TooltipString = 'Altitude to climb (m)';
Fields(14).TooltipString = 'Regulations applicable to the aircraft';
Fields(15).TooltipString = 'Minimum airport class required for the aircraft, limiting maximum wing span';

% Add defaults
Fields(5).String = '11280';
Fields(9).String = '10000';
Fields(10).String = '30';
Fields(12).String = '10';
Fields(13).String = '4000';
Fields(14).Value = 2;
Fields(15).Value = 3;


%% Additional mission buttons

width=push.Position(3); % width of a button

AddM = copyobj(push,tab);
AddM.Position(2) = topAlign-0.03;
AddM.String = 'Add Mission';
AddM.Callback = @addMission_Callback;
AddM.TooltipString = 'Create new additional mission';

RemM = copyobj(push,tab);
RemM.Position(1:2) = [AddM.Position(1)+width, topAlign-0.03];
RemM.String= 'Delete Mission';
RemM.Callback = @removeMission_Callback;
RemM.TooltipString = 'Delete currently shown additional mission';

CopM = copyobj(push,tab);
CopM.Position(1:2) = [RemM.Position(1)+width, topAlign-0.03];
CopM.String = 'Copy Mission';
CopM.Callback = @copyMission_Callback;
CopM.TooltipString = 'Copy the currently shown additional mission, or the primary mission';


%% Secondary missions panel

SMbox = uipanel(tab);
SMbox.Title = 'Additional missions';
SMbox.FontSize = 10;
SMbox.Position = [halfAlign, 0.01, 0.46, 0.8];

tg = uitabgroup(SMbox);
tg.Units = 'Normalized';
tg.Position = [0 0 1 0.98];
numTabs = 1;

function addMission_Callback(source,eventdata) 
% Add tab for secondary mission(s)
    
    numTabs=numTabs+1;
    missionTab = uitab(tg,'Title',['Mission ' num2str(numTabs)]);
    
    labelNames2 = labelNames(1:6);
    tagNames2 = cellfun(@(n) [n '_' num2str(numTabs)],tagNames(1:6),'UniformOutput',0);
    
    nL2 = length(labelNames2);
    SMdistr = flip(linspace(0.55,0.9,nL2));
    SMalign = 0.35;
    
    label2 = uicontrol(missionTab,'Style','Text');
    label2.Units = 'Normalized';
    label2.HorizontalAlignment = 'right';

    field2 = uicontrol(missionTab,'Style','Edit');
    field2.Units = 'Normalized';
    
    for j = 1:nL2
        Labels2(j,1) = copyobj(label2,missionTab);
        Labels2(j).Position = [0.01 SMdistr(j) SMalign 0.07];
        Labels2(j).String = [labelNames2{j} ':'];
    end
    
    for j = 1:nL2
        Fields2(j,1) = copyobj(field2,missionTab);
        Fields2(j).Position = [SMalign+0.05 SMdistr(j)+0.03 0.9-SMalign 0.05];
        Fields2(j).Tag = tagNames2{j};
    end
    
    delete(label2)
    delete(field2)

end

function removeMission_Callback(source,eventdata)
    % Remove top tab
    delete(tg.SelectedTab);
end

function copyMission_Callback(source,eventdata)
    numTabs=numTabs+1;
    % Check if there is a secondary mission to copy
    if ~isempty(tg.Children)
        newtab = copyobj(tg.SelectedTab,tg);
        newtab.Title = ['Mission ' num2str(numTabs)];

        % Find field for the mission name
        for j=1:length(newtab.Children)
            if strcmpi(newtab.Children(j).Tag,'mission name_2')
                break
            end
        end
        
        % Place '_copy' after original name
        newtab.Children(j).String = [newtab.Children(j).String '_copy'];
    else
        newtab = uitab(tg,'Title','Mission 2');
        
        % Copy primary mission if no secondary mission exists yet
        for j=1:6
            Labels2(j,1) = copyobj(Labels(j),newtab);
            Fields2(j,1) = copyobj(Fields(j),newtab);
            Fields2(j).Tag = [Fields2(j).Tag '_2'];
        end
        
        % Rename mission
        Fields2(1).String = 'Secondary mission';
    end
    
    % Set copied tab to front
    tg.SelectedTab = newtab;
end

%% Delete bases
delete(label)
delete(field)
delete(pop)
delete(push)

end

