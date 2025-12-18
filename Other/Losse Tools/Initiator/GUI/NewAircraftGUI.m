function f = NewAircraftGUI(Controller)
% Create a Graphical User Interface to make a new aircraft input file.
close all

global figurePath
figurePath = ['.' filesep 'GUI' filesep 'Figures'];
addpath(genpath(figurePath))

% Create figure window
f = figure(1);
clf
% f.Visible = 'off';
f.Name = 'Initiator';
f.NumberTitle = 'off';
f.Units = 'Normalized';
% f.Position = [0.2 0.2 0.6 0.6];
f.Position = [0.4 0.2 0.6 0.6];
% f.MenuBar = 'None';
f.Resize = 'off';

% Create tabs
tg = uitabgroup(f);
tg.Units = 'Normalized';
tg.Position = [0 0 1 1];
tg.SelectionChangedFcn = @TabChange_Callback;

% If separate functions are building tabs, making changes to tabs (such as
% plotting the updated AC) with nested functions is impossible without 
% using labels of these functions.
[t1,S{1},L{1}] = tab_TLR(tg);
[t2,S{2},L{2}] = tab_AC(tg);
[t3,S{3},L{3}] = tab_PC(tg);
% t4 = uitab(tg,'Title','Architecture');
% t5 = uitab(tg,'Title','Parameters');

f.Visible = 'on';

    function TabChange_Callback(source,eventdata)
        % Run the internal select/leave tab functions
        L{eventdata.OldValue.UserData}();
        S{eventdata.NewValue.UserData}();
    end

end
