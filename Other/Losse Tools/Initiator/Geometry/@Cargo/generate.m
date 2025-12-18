function generate(obj,local)
%GENERATE Generates the Cargo bay

N = size(obj.Positions,1);

error('If this is actually used, check if local geometry (XYZ) is produced!')

if N > 0
    % create ULD parts
    names = arrayfun(@(n) strcat('ULD-',num2str(n)),1:N,'UniformOutput',false);
    obj.ULDs = cellfun(@(name) ULD(name,obj.Controller),names,'UniformOutput',false);
    
    % assign properties
    cellfun(@(ULD) assignProps(obj.ULDData,obj.Name,ULD),obj.ULDs);
    
    % set positions
    for i = 1:N
        obj.ULDs{i}.Position = obj.Positions(i,:);% + obj.Position;
%         obj.ULDs{i}.Mirror = obj.Mirrors(i);
    end
    
    % Get geometry
    X = obj.ULDs{1}.getGeometry; 
    meshSize = size(X);
    X = zeros(meshSize(1),N*meshSize(2));
    Y = X;
    Z = X;
    for i = 1:N
        ind = 2*i-1:2*i;
        [X(:,ind),Y(:,ind),Z(:,ind)] = obj.ULDs{i}.getGeometry;
    end
    
    obj.X = X;
    obj.Y = Y;
    obj.Z = Z;
end

    generate@Geometry(obj)

end

function assignProps(ULDData,location,ULD)
    varNames = fieldnames(ULDData);
    varNames = varNames(~(ismember(varNames,'name') + ismember(varNames,'description')));
    for i = 1:length(varNames)
        ULD.(varNames{i}) = ULDData.(varNames{i});
        ULD.Location = location;
    end
end