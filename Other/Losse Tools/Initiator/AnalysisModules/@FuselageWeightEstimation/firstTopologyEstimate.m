function [ Topology ] = firstTopologyEstimate( obj )
%FIRSTTOPOLOGYESTIMATE Creates a first estimate of the topology in the
%fuselage. For each section, this topology contains a panel for each arc
%and for the trapezoid members. These panels contain the laminate and
%stiffener properties. Moreover, each section contains a frame.

Topology = struct;
Topology.Arc1 = {};
Topology.Arc2 = {};
Topology.Arc3 = {};
Topology.Ceiling = {};
Topology.Wall = {};
Topology.Floor = {};
Topology.Frames = {};

Sections = obj.Sections;

r1CenterSections = obj.AvgValues(Sections.r1)';
r2CenterSections = obj.AvgValues(Sections.r2)';
r3CenterSections = obj.AvgValues(Sections.r3)';

a1CenterSections = obj.AvgValues(Sections.a1)';
a2CenterSections = obj.AvgValues(Sections.a2)';
a3CenterSections = obj.AvgValues(Sections.a3)';

%% Materials
[ udMat, weaveMat ] = GenerateStandardMaterials( );
%% Plies
[ UD0, UD90, UD45, UDm45, pm45, pm090 ] = CreateStandardPlies( udMat, weaveMat );

startLam = Laminate;
startLam.StackingSequence = {};
startLam.StackingSequence{end+1} = pm45;

panel = StiffenedPanel;
skin = Panel;
skin.Laminate = startLam;
panel.SkinPanel = skin;

%% Create Panels
for i = 1:length(Sections)-1
    % Check whether these now all refer to different objects or that Matlab
    % only points to the same panel
    a = Sections.x(i+1) - Sections.x(i);
    b1 = r1CenterSections(i) * a1CenterSections(i);
    b2 = r2CenterSections(i) * a2CenterSections(i);
    b3 = r3CenterSections(i) * a3CenterSections(i);
    Topology.Arc1{end+1} = panel;
    Topology.Arc1{end}.SkinPanel.Radius = r1CenterSections(i);
    Topology.Arc1{end}.SkinPanel.Length = a;
    Topology.Arc1{end}.SkinPanel.Width = b1;
    Topology.Arc2{end+1} = panel;
    Topology.Arc2{end}.SkinPanel.Radius = r2CenterSections(i);
    Topology.Arc1{end}.SkinPanel.Length = a;
    Topology.Arc1{end}.SkinPanel.Width = b2;
    Topology.Arc3{end+1} = panel;
    Topology.Arc3{end}.SkinPanel.Radius = r3CenterSections(i);
    Topology.Arc1{end}.SkinPanel.Length = a;
    Topology.Arc1{end}.SkinPanel.Width = b3;
    
end

end

