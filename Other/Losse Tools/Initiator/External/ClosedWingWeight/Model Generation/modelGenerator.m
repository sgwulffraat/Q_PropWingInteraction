function Model = modelGeneratorTest(Input)
% The model generator module generates the structural beam element
% representation of the primary wing structure. An initial cross-sectional
% design is applied to each beam cross-section, which is to be used in the
% initial stiffness convergence iteration. The model is represented in a
% structure format.

Model = struct(); % Initiate the model structure
Model.CrossSection = Input.Variables.CrossSection; % Specify the cross-sectional design type
n = Input.Variables.N; % Extract the number of beam elements per wing from the input structure

Names = fieldnames(Input.Geometry); % Retrieve the wing section names from the input structure
Model.Names = Names;
% Initiate all variables in the model structure
Model.LEPositions = [];
Model.SparPositions = [];
Model.Chords = [];
Model.Twists = [];
Model.NodeTypes = cell((length(Names)*n)+1,1);
Model.SupportAngles = [];
Model.Maxt_c = [];
Model.t_c = [];
Model.y_c = [];
Model.z_cUp = [];
Model.z_cLow = [];
Model.l = [];
Model.A = [];
Model.t = [];
Model.AAvg = [];
Model.tAvg = [];
Model.w = [];
Model.h = [];
Model.wAvg = [];
Model.hAvg = [];
Model.BeamNodes = [];
NodeNo = 1;
Model.NodalLEPos = [];
Model.NodalNodes = [];
Model.AirfoilZOrientation = [];

% Specify initial dimensions for the cross-sectional design variables
if strcmp(Model.CrossSection,'quad')
    AInit = [3e-2 3e-2 3e-2 3e-2];
    tInit = [3e-2 3e-2 3e-2 3e-2];
elseif strcmp(Model.CrossSection,'hex')
    AInit = [3e-2 3e-2 3e-2 3e-2 3e-2 3e-2];
    tInit = [3e-2 3e-2 3e-2 3e-2 3e-2 3e-2];
end

ConstraintPositions = [];
ConstraintTypes = {};
BeamNo = 1;
for k = 1:length(Names) % Loop through all wing sections to define the beam element model
    Model.SurfaceBeams.(Names{k}).Beams = [];
    ConstraintPositionsInit = [];
    ConstraintTypesInit = {};
    z = [];
    l = 1;
    while isfield(Input.Geometry.(Names{k}).Constraints,strcat('Constraint',num2str(l))) % Loop through all constraints on the wing section to extract the data
        ConstraintPositionsInit = cat(1,ConstraintPositionsInit,Input.Geometry.(Names{k}).Constraints.(strcat('Constraint',num2str(l))).Position); % Add the constraint position to ConstraintPositions matrix
        ConstraintTypesInit = cat(1,ConstraintTypesInit,Input.Geometry.(Names{k}).Constraints.(strcat('Constraint',num2str(l))).Type); % Add the constraint type to ConstraintTypes matrix
        ConstraintPositions = cat(1,ConstraintPositions,Input.Geometry.(Names{k}).Constraints.(strcat('Constraint',num2str(l))).Position); % Add the constraint position to ConstraintPositions matrix
        ConstraintTypes = cat(1,ConstraintTypes,Input.Geometry.(Names{k}).Constraints.(strcat('Constraint',num2str(l))).Type); % Add the constraint type to ConstraintTypes matrix
        if strcmpi(ConstraintTypesInit{end},'Support')
            Model.SupportAngles = cat(1,Model.SupportAngles,Input.Geometry.(Names{k}).Constraints.(strcat('Constraint',num2str(l))).Angles); % Specify the angles for the support constraints
        end
        l = l + 1;
    end  
%     z = n*ones(1,length(ConstraintTypesInit)-1);
    for m = 2:length(ConstraintTypesInit)
        z = cat(1,z,round((norm(ConstraintPositionsInit(m,:)-ConstraintPositionsInit(m-1,:)))/(norm(ConstraintPositionsInit(length(ConstraintTypesInit),:)-ConstraintPositionsInit(1,:)))*n)); % Determine the number of elements between constraints, such that a node is placed at the intermediate constraint
    end
    END = 1;
    while sum(z) ~= n;
        if END == 1;
            z(end) = z(end)-1; % For the rare case that an exact .5 is encountered in round(), which leads to an extra element in the section, remove one element between the last two constraints
            END = 0;
        else
            z(1) = z(1)-1; % For the rare case that an exact .5 is encountered in round(), which leads to an extra element in the section, remove one element between the last two constraints
            END = 1;
        end
    end
    while any(z==0); % Check if none of the elements has size zero
        ixZero = find(z==0);
        ixMax = find(z==max(z));
        z(ixZero(1)) = z(ixZero(1))+1;
        z(ixMax(1)) = z(ixMax(1))-1;
    end
    ChordInit = [];
    TwistInit = [];
    Maxt_cInit = [];
    OrientationInit = [];
    SparPosInit = [];
    t_cInit = [];
    y_cInit = [];
    z_cUpInit = [];
    z_cLowInit = [];
    PosInit = [];
    for j = 1:length(Input.Geometry.(Names{k}).Sections)
        ChordInit = cat(1,ChordInit,Input.Geometry.(Names{k}).Sections{j}.Chord); % Define the chord length at the first node of the wing section
        TwistInit = cat(1,TwistInit,Input.Geometry.(Names{k}).Sections{j}.Twist); % Define the twist angle at the first node of the wing section
        Maxt_cInit = cat(1,Maxt_cInit,findt_c(Input.Geometry.(Names{k}).Sections{j}.Airfoil{1},findPosMaxThickness(Input.Geometry.(Names{k}).Sections{j}.Airfoil{1}))); % Define maximum t_c at the first node of the wing section
        OrientationInit = cat(1,OrientationInit,Input.Geometry.(Names{k}).Sections{j}.Orientation);
        PosInit = cat(1,PosInit,Input.Geometry.(Names{k}).Sections{j}.Position); % Define the chord length at the first node of the wing section
        if strcmp(Model.CrossSection,'quad')
            SparPosInit = cat(1,SparPosInit,Input.Geometry.(Names{k}).Sections{j}.SparPositions); % Define the chordwise spar positions at the first node of the wing section for the rectangular cross-section model
            t_cInit = cat(1,t_cInit,[findt_c(Input.Geometry.(Names{k}).Sections{j}.Airfoil{1},SparPosInit(j,1)) ...
                findt_c(Input.Geometry.(Names{k}).Sections{j}.Airfoil{1},SparPosInit(j,2))]); % Define t_c of the airfoil at the front spar location at the first node of the wing section
            [y_c, z_cUp,z_cLow] = findt_cBetweenSpars(Input.Geometry.(Names{k}).Sections{j}.Airfoil{1},SparPosInit(j,1),SparPosInit(j,2)); % Define t_c of the airfoil between the 
            y_cInit = cat(1,y_cInit,y_c);
            z_cUpInit = cat(1,z_cUpInit,z_cUp);
            z_cLowInit = cat(1,z_cLowInit,z_cLow);
        elseif strcmp(Model.CrossSection,'hex')  
            StartSparPos = [Input.Geometry.(Names{k}).Sections{1}.SparPositions(1) ... % Define the front spar chordwise position at the first node of the wing section
                findPosMaxThickness(Input.Geometry.(Names{k}).Sections{1}.Airfoil{1}) ... % Define the chordwise maximum thickness position at the first node of the wing section
                Input.Geometry.(Names{k}).Sections{1}.SparPositions(2)]; % Define the rear spar chordwise position at the first node of the wing section
            EndSparPos = [Input.Geometry.(Names{k}).Sections{2}.SparPositions(1) ... % Define the front spar chordwise position at the last node of the wing section
                findPosMaxThickness(Input.Geometry.(Names{k}).Sections{2}.Airfoil{1}) ... % Define the chordwise maximum thickness position at the last node of the wing section
                Input.Geometry.(Names{k}).Sections{2}.SparPositions(2)]; % Define the rear spar chordwise position at the last node of the wing section
            Startt_c = [findt_c(Input.Geometry.(Names{k}).Sections{1}.Airfoil{1},StartSparPos(1)) ... % Define t_c of the airfoil at the front spar chordwise position at the first node of the wing section
                findt_c(Input.Geometry.(Names{k}).Sections{1}.Airfoil{1},StartSparPos(2)) ... % Define t_c of the airfoil at the chordwise maximum thickness position at the first node of the wing section
                findt_c(Input.Geometry.(Names{k}).Sections{1}.Airfoil{1},StartSparPos(3))]; % Define t_c of the airfoil at the rear spar chordwise position at the first node of the wing section
            Endt_c = [findt_c(Input.Geometry.(Names{k}).Sections{2}.Airfoil{1},EndSparPos(1)) ... % Define t_c of the airfoil at the front spar chordwise position at the last node of the wing section
                findt_c(Input.Geometry.(Names{k}).Sections{2}.Airfoil{1},EndSparPos(2)) ... % Define t_c of the airfoil at the chordwise maximum thickness position at the last node of the wing section
                findt_c(Input.Geometry.(Names{k}).Sections{2}.Airfoil{1},EndSparPos(3))]; % Define t_c of the airfoil at the rear spar chordwise position at the last node of the wing section
        end
    end
    % Initiate all variables at the constraint locations
    ConstraintChords = [];
    ConstraintSparPos = [];
    ConstraintTwists = [];
    Constraintt_c = [];
    ConstraintMaxt_c = [];
    Constrainty_c = [];
    Constraintz_cUp = [];
    Constraintz_cLow = [];
    ConstraintOrientation = [];
    SectionPosLoc = [];
    ConstraintPosLoc = [];
    maxindex = find(abs(PosInit(end,:)-PosInit(1,:)) == max(abs(PosInit(end,:)-PosInit(1,:)))==1);
    for j = 1:length(ChordInit)  
        SectionPosLoc = cat(1,SectionPosLoc,abs(PosInit(j,maxindex)-PosInit(1,maxindex))/abs((PosInit(end,maxindex)-PosInit(1,maxindex))));
    end
    for j = 1:length(ConstraintTypesInit)
        ConstraintPosLoc = cat(1,ConstraintPosLoc,abs(ConstraintPositionsInit(j,maxindex)-ConstraintPositionsInit(1,maxindex))/abs((ConstraintPositionsInit(end,maxindex)-ConstraintPositionsInit(1,maxindex))));
    end
    
    for q = 1:length(ConstraintTypesInit) % Loop over all constraints in the current wing section
        ConstraintChords = cat(1,ConstraintChords,interp1(SectionPosLoc,ChordInit,ConstraintPosLoc(q),'linear')); % Interpolate between the chord lengths at the first and last element to find the chord length at every constraint
        ConstraintSparPos = cat(1,ConstraintSparPos,interp1(SectionPosLoc,SparPosInit,ConstraintPosLoc(q),'linear'));
        ConstraintTwists = cat(1,ConstraintTwists,interp1(SectionPosLoc,TwistInit,ConstraintPosLoc(q),'linear')); % Interpolate between the twist angles at the first and last element to find the twist angles at every constraint
        Constraintt_c = cat(1,Constraintt_c,interp1(SectionPosLoc,t_cInit,ConstraintPosLoc(q),'linear')); % Interpolate between the t_c ratios at the first and last element to find the t_c ratios at every constraint
        ConstraintMaxt_c = cat(1,ConstraintMaxt_c,interp1(SectionPosLoc,Maxt_cInit,ConstraintPosLoc(q),'linear')); % Interpolate between the maximum t_c ratio at the first and last element to find the maximum t_c ratio at every constraint
        Constraintz_cUp = cat(1,Constraintz_cUp,interp1(SectionPosLoc,z_cUpInit,ConstraintPosLoc(q),'linear'));
        Constraintz_cLow = cat(1,Constraintz_cLow,interp1(SectionPosLoc,z_cLowInit,ConstraintPosLoc(q),'linear'));
        Constrainty_c = cat(1,Constrainty_c,interp1(SectionPosLoc,y_cInit,ConstraintPosLoc(q),'linear'));
        ConstraintOrientation = cat(1,ConstraintOrientation,interp1(SectionPosLoc,OrientationInit,ConstraintPosLoc(q),'linear'));
    end
    
    f = 1;
    for p = 1:length(z) % Loop through the number of element distributions in the wing section
        s = linspace(0,1,z(p)+1)'; % Determine the spacing between the two constraints as function of the number of elements
        %% CHECK
        t = sort(cat(1,s,s(2:end-1))); % Duplicate all except the boundary values 
        %% CHECK
        for j = 1:length(t)
            Model.LEPositions = cat(1,Model.LEPositions,(1-t(j))*ConstraintPositionsInit(p,:) + t(j)*ConstraintPositionsInit(p+1,:)); % Interpolate between the leading edge positions at the constraints to find the leading edge positions at every node
            Model.SparPositions = cat(1,Model.SparPositions,(1-t(j))*ConstraintSparPos(p,:) + t(j)*ConstraintSparPos(p+1,:)); % Interpolate between the spar positions at the constraints to find the spar positions at every node
            Model.Chords = cat(1,Model.Chords,(1-t(j))*ConstraintChords(p,:) + t(j)*ConstraintChords(p+1,:)); % Interpolate between the chord lengths at the constraints to find the chord length at every node
            Model.Twists = cat(1,Model.Twists,(1-t(j))*ConstraintTwists(p,:) + t(j)*ConstraintTwists(p+1,:)); % Interpolate between the twist angles at the constraints to find the twist angles at every node
            Model.t_c = cat(1,Model.t_c,(1-t(j))*Constraintt_c(p,:) + t(j)*Constraintt_c(p+1,:)); % Interpolate between the t_c ratios at the constraints to find the t_c ratios at every node
            Model.Maxt_c = cat(1,Model.Maxt_c,(1-t(j))*ConstraintMaxt_c(p,:) + t(j)*ConstraintMaxt_c(p+1,:)); % Interpolate between the maximum t_c ratios at the constraints to find the maximum t_c ratios at every node
            Model.y_c = cat(1,Model.y_c,(1-t(j))*Constrainty_c(p,:) + t(j)*Constrainty_c(p+1,:)); % Interpolate between the y_c ratios at the constraints to find the y_c ratio at each node
            Model.z_cLow = cat(1,Model.z_cLow,(1-t(j))*Constraintz_cLow(p,:) + t(j)*Constraintz_cLow(p+1,:));
            Model.z_cUp = cat(1,Model.z_cUp,(1-t(j))*Constraintz_cUp(p,:) + t(j)*Constraintz_cUp(p+1,:));
            Model.AirfoilZOrientation = cat(1,Model.AirfoilZOrientation,(1-t(j))*ConstraintOrientation(p,:) + t(j)*ConstraintOrientation(p+1,:));
        end 
        for j = 1:length(s)-1
            Model.BeamNodes = cat(1,Model.BeamNodes,[NodeNo, NodeNo + 1]);
            Model.SurfaceBeams.(Names{k}).Beams(f) = BeamNo;
            f = f +1;
            BeamNo = BeamNo + 1;
            NodeNo = NodeNo + 2;
        end
%         for r = 1:z(p)-1
%             Model.NodeTypes = cat(1,Model.NodeTypes,'Free'); % All nodes in between constraints are assumed to be free of external boundary conditions
%         end
%         Model.NodeTypes = cat(1,Model.NodeTypes,ConstraintTypesInit{p+1}); % Add all node types to the NodeTypes vector  
    end
    
end

% Duplicates = [];
% for j = 2:length(Model.Chords)
%     if all(abs(Model.LEPositions(j,:)-Model.LEPositions(j-1,:))<= 1E-3) % Determine which leading edge positions are duplicates, by checking the distance between them
%         Duplicates = cat(1,Duplicates,j); % Add the duplicate indices to the 'Duplicates' vector
%     end
% end

% k = 0;
% for j = 1:length(Duplicates) % Remove all duplicate entries from the generated beam element model
%     Model.LEPositions(Duplicates(j)-k,:) = [];
%     Model.SparPositions(Duplicates(j)-k,:) = [];
%     Model.Chords(Duplicates(j)-k,:) = [];
%     Model.Twists(Duplicates(j)-k,:) = [];
%     Model.t_c(Duplicates(j)-k,:) = [];
%     Model.Maxt_c(Duplicates(j)-k,:) = [];
%     k = k +1;
% end

for j = 1:size(Model.LEPositions,1) % Loop through all beam element nodes
%     Model.TEPositions(j,1:3) = Model.LEPositions(j,1:3) + ... 
%         [Model.Chords(j)*cosd(Model.Twists(j)),0,-1*Model.Chords(j)*sind(Model.Twists(j))]; % Define the trailing edge position using the leading edge position, chord length and twist angle
    Model.TEPositions(j,1:3) = Model.LEPositions(j,1:3) + ... 
            [Model.Chords(j),0,0]; % Define the trailing edge position using the leading edge position, chord length and twist angle
    t = mean(Model.SparPositions(j,[1,end])); % Define the midway x_c between the front and rear spar 
        Model.NodePositions(j,1:3) = (1-t)*Model.LEPositions(j,:) + t*Model.TEPositions(j,:); % Assume the elastic centre to be on the chord line halfway between the spars
end

for i = 1:length(AInit)
    Model.A = cat(2,Model.A,AInit(i)*ones(size(Model.LEPositions,1),1)); % Set an initial boom area distribution for every beam element node
end
for i = 1:length(tInit)
    Model.t = cat(2,Model.t,tInit(i)*ones(size(Model.LEPositions,1),1)); % Set an skin thickness distribution for every beam element node
end

Model.FrontSparPos = [];
Model.RearSparPos = [];
for j = 1:size(Model.LEPositions,1)
    Model.FrontSparPos = cat(1,Model.FrontSparPos,(1-Model.SparPositions(j,1)).*Model.LEPositions(j,:) + Model.SparPositions(j,1).*Model.TEPositions(j,:)); % Determine the position of the front spar in global x,y,z coordinates
    Model.RearSparPos = cat(1,Model.RearSparPos,(1-Model.SparPositions(j,end)).*Model.LEPositions(j,:) + Model.SparPositions(j,end).*Model.TEPositions(j,:)); % Determine the position of the rear spar in global x,y,z coordinates
    if strcmp(Model.CrossSection,'quad')
        Model.wPerp(j,1) = norm(Model.FrontSparPos(j,:)-Model.RearSparPos(j,:)); % Determine the width of the rectangular cross-sectional model, see definition figure
        Model.h(j,1) = Model.t_c(j,1)*Model.Chords(j); % Determine the height of the rectangular cross-sectional model, see definition figure
        Model.h(j,2) = Model.t_c(j,2)*Model.Chords(j); % Determine the height of the rectangular cross-sectional model, see definition figure
    elseif strcmp(Model.CrossSection,'hex')
        MidSparPos = (1-Model.SparPositions(j,2)).*Model.LEPositions(j,:) + Model.SparPositions(j,2).*Model.TEPositions(j,:); % Determine the position of the of centre between boom 2 and 5, see definition figure 
        Model.w(j,1) = norm(Model.FrontSparPos-MidSparPos); % Determine w1 for the hexagonal cross-section, see definition figure
        Model.w(j,2) = norm(MidSparPos-Model.RearSparPos); % Determine w2 for the hexagonal cross-section, see definition figure
        Model.h(j,1) = Model.t_c(j,1)*Model.Chords(j); % Determine h1 for the hexagonal cross-section, see definition figure
        Model.h(j,2) = Model.t_c(j,2)*Model.Chords(j); % Determine h2 for the hexagonal cross-section, see definition figure
        Model.h(j,3) = Model.t_c(j,3)*Model.Chords(j); % Determine h3 for the hexagonal cross-section, see definition figure
    end
end

[~, IA, ~] = uniquetol(Model.LEPositions,1E-5,'ByRows',true);
selected(IA)=true; % selected must not exist
Model.NodalLEPos = Model.LEPositions(selected,:);

% Apply the boundary conditions
[~, IA, ~] = uniquetol(ConstraintPositions,1E-5,'ByRows',true);
selected2(IA)=true; % selected must not exist
ConstraintPositions = ConstraintPositions(selected2,:);
ConstraintTypes = ConstraintTypes(selected2);

for j = 1:length(ConstraintTypes)
    for i = 1:size(Model.NodalLEPos,1)
        if all(abs(Model.NodalLEPos(i,:)-ConstraintPositions(j,:))<1e-5)
            Model.NodeTypes{i} = ConstraintTypes(j);
        end
    end
end

for j = 1:length(Model.NodeTypes)
    if isempty(Model.NodeTypes{j})
        Model.NodeTypes{j} = 'pin';
    end
end

for j = 1:size(Model.LEPositions,1)
    idx = find(ismembertol(Model.NodalLEPos,Model.LEPositions(j,:),1E-5,'ByRows',true));
    Model.NodalNodes = cat(1,Model.NodalNodes,idx);
end


for j = 1:size(Model.BeamNodes,1)
    Model.l(j,1) = norm(Model.NodePositions(Model.BeamNodes(j,1),:)-Model.NodePositions(Model.BeamNodes(j,2),:)); % Determine the length of all beam elements
end

%% Allign widths

[lambda, ~] = directionCosines(Model);

for i = 1:length(Model.l)
    Elements = getBeamNodes(Model,i);
    lambdaLoc = lambda{i};
    for k = 1:2
        Model.w(Elements(k),1) = Model.wPerp(Elements(k),1)*abs(lambdaLoc(2,1));
    end
end

if strcmp(Model.CrossSection,'quad')
    Model.CrossArea = (Model.h(:,1)+Model.h(:,2))/2.*Model.w;
    Model.h = Model.h(:,1); % Remove the rear spar height as model variable, but keep the height constant through the cross-section
end

for i = 1:length(Model.l)
    Model.AAvg = cat(1,Model.AAvg,(Model.A((i-1)*2+1,:)+Model.A((i-1)*2+2,:))/2); % Determine the average boom areas of all beam elements
    Model.tAvg = cat(1,Model.tAvg,(Model.t((i-1)*2+1,:)+Model.t((i-1)*2+2,:))/2); % Determine the skin thicknesses of all beam elements
    Model.wAvg = cat(1,Model.wAvg,(Model.w(Model.BeamNodes(i,1),:)+Model.w(Model.BeamNodes(i,2),:))/2); % Determine the average wingbox widths all beam elements
    Model.hAvg = cat(1,Model.hAvg,(Model.h(Model.BeamNodes(i,1),:)+Model.h(Model.BeamNodes(i,2),:))/2); % Determine the average wingbox heights of all beam elements
end

%% Allign airfoils

% for i = 1:length(Model.l)
%     Elements = getBeamNodes(Model,i);
%     Orientation = getBeamNodeOrientation(Model,i);
%     for k = 1:2
%         T = Orientation(k,:)*lambda{i}';
%         Model.z_cLow(Elements(k),:) = T(3)*Model.z_cLow(Elements(k),:);
%         Model.z_cUp(Elements(k),:) = T(3)*Model.z_cUp(Elements(k),:);
%     end
% end

end
