function [X,Y,Z] = getFuelTankGeometry(obj,local)
%GETFUELTANKGEOMETRY Returns the fuel tank geometry definded by the outer
%spars and the FuelTankSpanPosition property

if obj.FuelTank.HasTank
    if isempty(obj.FuelTank.SpanPosition)
        error('No FuelTankSpanPosition set!');
    end
    
    if isempty(obj.Spars)
        error('No spars in wing!');
    end
    
    obj.getGeometry;
    
    sparLocations = obj.getSparLocations;
    
    % get first spar which goes through the whole wing
    idx = find(sum(isnan(sparLocations)) == 0,1,'first');
    [X1,Y1,Z1] = obj.Spars(idx).getGeometry;
    
    if obj.Controller.getSetting('UseAuxiliarySparForFuelTank');
        % get last spar which goes through the whole wing
        idx = find(sum(isnan(sparLocations)) == 0,1,'last');
        [X2,Y2,Z2] = obj.Spars(idx).getGeometry;
    else
        % get second spar
        [X2,Y2,Z2] = obj.Spars(idx+1).getGeometry;
        % get last spar which goes through the whole wing
        idx = find(sum(isnan(sparLocations)) == 0,1,'last');
        [Xa,Ya,Za] = obj.Spars(idx).getGeometry;
        if ~all(size(Y2) == size(Ya))
            startRow = find(Ya == Y2(1),1,'first')-1;
            endRow = find(Ya == Y2(end),1,'first')+1;
            X2 = [Xa(1:startRow,:); X2; Xa(endRow:end,:)];
            Y2 = [Ya(1:startRow,:); Y2; Ya(endRow:end,:)];
            Z2 = [Za(1:startRow,:); Z2; Za(endRow:end,:)];
        end
    end
    
    if obj.Symmetric
        X1 = X1(1:end/2,:);
        Y1 = Y1(1:end/2,:);
        Z1 = Z1(1:end/2,:);
        X2 = X2(1:end/2,:);
        Y2 = Y2(1:end/2,:);
        Z2 = Z2(1:end/2,:);
        wingSpan = obj.Span/2;
    else
        wingSpan = obj.Span;
    end
    
    X = [X1 fliplr(X2) X1(:,1)];
    Y = [Y1 fliplr(Y2) Y1(:,1)];
    Z = [Z1 fliplr(Z2) Z1(:,1)];

    % Make local coordinates
    [X,Y,Z] = obj.translate(X,Y,Z,-obj.Position);
    [X,Y,Z] = obj.rotate(X,Y,Z,-obj.Orientation);
       
%     if obj.Mirror
%         Y = -Y;
%     end
    
    % add rows for end and start points
    X = [X;zeros(2,5)];
    Y = [Y;zeros(2,5)];
    Z = [Z;zeros(2,5)];
    
    % get begin and end points of the fuel tank and interpolate X and Z
    startY = min(obj.FuelTank.SpanPosition)*wingSpan;
    endY = max(obj.FuelTank.SpanPosition)*wingSpan;
    
    for i = 1:5
        X(end-1:end,i) = [interp1(Y(1:end-2,i),X(1:end-2,i),startY,'linear')...
            interp1(Y(1:end-2,i),X(1:end-2,i),endY,'linear')];
        Y(end-1:end,i) = [startY endY];
        Z(end-1:end,i) = [interp1(Y(1:end-2,i),Z(1:end-2,i),startY,'linear')...
            interp1(Y(1:end-2,i),Z(1:end-2,i),endY,'linear')];
    end
    
    % remove points outside of fuel tank
    ind = ~((Y(:,1) < startY) + (Y(:,1) > endY));
    X = X(ind,:);
    Y = Y(ind,:);
    Z = Z(ind,:);
    [Y,ind] = unique(Y,'rows');
    X = X(ind,:);
    Z = Z(ind,:);
    
%     if obj.Mirror
%         Y = -Y;
%     end
    
    % rotate and translate back to global coordinates
    if nargin==1
        local = false;
    end
    if ~local
        [X,Y,Z] = obj.rotate(X,Y,Z,obj.Orientation);
        [X,Y,Z] = obj.translate(X,Y,Z,obj.Position);
    end
    
end

