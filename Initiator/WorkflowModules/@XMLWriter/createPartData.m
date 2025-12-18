function partData = createPartData(ThePart)
%CREATEPARTDATA Creates a data structure which is writable to XML

partData = struct;
partProperties = properties(ThePart);
ClassMetaData = metaclass(ThePart);

if ~isempty(partProperties)
    % strip unwanted properties
    partProperties = partProperties(~(strcmp(partProperties,'uGridSize') +...
        strcmp(partProperties,'vGridSize') + strcmp(partProperties,'FrontWing') + ...
        strcmp(partProperties,'RearWing')));
    for i = 1:length(partProperties)
        currentProperty = partProperties{i};
        for j = 1:length(ClassMetaData.PropertyList)
            if strcmp(ClassMetaData.PropertyList(j).Name,currentProperty)
                setAccess = ClassMetaData.PropertyList(j).SetAccess;
                getAccess = ClassMetaData.PropertyList(j).GetAccess;
                break
            end
        end
        
        if strcmp(setAccess,'public') && strcmp(getAccess,'public') && ...
                ~ismember(currentProperty,ThePart.GeneratedProperties)
            switch currentProperty
                case 'Sections'
                    for u = 1:length(ThePart.(currentProperty))
                        partData.(['Airfoil',num2str(u)]) = XMLWriter.createPartData(ThePart.(currentProperty)(u));
                    end
                case 'Controls'
                    fieldName(1) = lower(fieldName(1));
                    partData.(fieldName) = '';
                    for s = 1:length(ThePart.(currentProperty))
                        if s > 1
                            partData.(fieldName) = [partData.(fieldName) ','];
                        end
                        partData.(fieldName) = [partData.(fieldName) ThePart.(currentProperty)(s)];
                    end
                case 'Position'
                    partData.position.x = ThePart.Position(1);
                    partData.position.y = ThePart.Position(2);
                    partData.position.z = ThePart.Position(3);
                case 'Orientation'
                    partData.orientation.phi = ThePart.Orientation(1);
                    partData.orientation.theta = ThePart.Orientation(2);
                    partData.orientation.psi = ThePart.Orientation(3);
                case 'CargoBay'
                    if isa(ThePart.(currentProperty),'Cargo')
                        partData.cargoBay = XMLWriter.createPartData(ThePart.(currentProperty));
                    end
                case 'Spars'
                    % Skip, since they are generated
                otherwise
                    fieldName = currentProperty;
                    fieldName(1) = lower(fieldName(1));
                    if ~isempty(ThePart.(currentProperty))
                        partData.(fieldName) = ThePart.(currentProperty);
                    end
            end
        end
    end
end
end