function X = SparsX(CurrentPart)
% Get sparlocation at the root of the wingpart
    if isa(CurrentPart,'Wing') || isa(CurrentPart,'Connector')
        SparLocations = CurrentPart.getSparLocations;
        X0 = CurrentPart.Position(1);
        XSpars = X0+SparLocations(1,:)*CurrentPart.RootChord;
        X = [min(XSpars) max(XSpars)];
    else
        [x,~,~] = CurrentPart.getGeometry;
        X = [min(min(x)) max(max(x))];
    end    
end