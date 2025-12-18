function Input = addControlSections(Input)
% Insert additional sections at the elevator start and end locations for AVL

FieldNames = fieldnames(Input.Geometry); % Retrieve the names of the sections of the wing
for j = 1:length(FieldNames) % Loop through all sections of the wing
    if isfield(Input.Geometry.(FieldNames{j}),'Control') % Check if a control surface exists on the current wing section
        ControlPositions = sort(Input.Geometry.(FieldNames{j}).Control.Elevator.Position); % Sort the spanwise start and end position of the elavator in ascending order
        l = 2;
        for k = 1:length(ControlPositions)
            if ControlPositions(k) == 0 % If the elevator is located at 0 spanwise position, add the input to the first section of the wing surface
                Input.Geometry.(FieldNames{j}).Sections{1}.Elevator = ...
                    [Input.Geometry.(FieldNames{j}).Control.Elevator.Gain, Input.Geometry.(FieldNames{j}).Control.Elevator.XHinge, 0, 0, 0, 1];
            elseif ControlPositions(k) == 1 % If the elevator is located at 1 spanwise position, add the input to the last section of the wing surface
                Input.Geometry.(FieldNames{j}).Sections{end}.Elevator = ...
                    [Input.Geometry.(FieldNames{j}).Control.Elevator.Gain, Input.Geometry.(FieldNames{j}).Control.Elevator.XHinge, 0, 0, 0, 1];
            else % If a different spanwise positions is encountered, a new section should be inserted into the geometry definition
                NewSection = struct(); % Initiate the structure for the new section
                NewSection.Elevator = [Input.Geometry.(FieldNames{j}).Control.Elevator.Gain, Input.Geometry.(FieldNames{j}).Control.Elevator.XHinge, 0, 0, 0, 1]; % Specify the elevator properties at the new section
                NewSection.Position = (1-ControlPositions(k))*Input.Geometry.(FieldNames{j}).Sections{1}.Position + ControlPositions(k)*Input.Geometry.(FieldNames{j}).Sections{end}.Position; % Interpolate between the positions of the first and last section to determine the positioning of the new section
                NewSection.SparPositions = (1-ControlPositions(k))*Input.Geometry.(FieldNames{j}).Sections{1}.SparPositions + ControlPositions(k)*Input.Geometry.(FieldNames{j}).Sections{end}.SparPositions; % Interpolate between the spar positions of the first and last section to determine the spar positioning of the new section
                NewSection.Chord = (1-ControlPositions(k))*Input.Geometry.(FieldNames{j}).Sections{1}.Chord + ControlPositions(k)*Input.Geometry.(FieldNames{j}).Sections{end}.Chord; % Interpolate between the chord lengths of the first and last section to determine the chord lengths of the new section
                NewSection.Twist = (1-ControlPositions(k))*Input.Geometry.(FieldNames{j}).Sections{1}.Twist + ControlPositions(k)*Input.Geometry.(FieldNames{j}).Sections{end}.Twist; % Interpolate between the twist angles of the first and last section to determine the twist angles of the new section
                if ControlPositions(k) < 0.5
                    NewSection.Airfoil = Input.Geometry.(FieldNames{j}).Sections{1}.Airfoil; % Use the closest airfoil for the newly created wing section
                else
                    NewSection.Airfoil = Input.Geometry.(FieldNames{j}).Sections{2}.Airfoil; % Use the closest airfoil for the newly created wing section
                end
                Input.Geometry.(FieldNames{j}).Sections = insert(Input.Geometry.(FieldNames{j}).Sections,NewSection,l); % Add the new section to input structure
                l = l+1;
            end
        end   
    end
            
end
end

function c = insert(c,ins,idx)
% Insert an element 'ins' at an index 'idx' into an array 'c'
c = [c(1:idx-1) {ins} c(idx:end)]; 
end