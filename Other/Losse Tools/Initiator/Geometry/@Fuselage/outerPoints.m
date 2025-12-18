function [X,Y,Z] = outerPoints(obj,direction,N)
%OUTERPOINTS Returns the outerpoints, number of sections is set by
%DefaultSectionCount or function input

if nargin < 3
    N = obj.DefaultSectionCount;
end
if nargin < 2
    direction = 'top';
end

X = obj.Surface.OML.X;
Y = obj.Surface.OML.Y;
Z = obj.Surface.OML.Z;

switch direction
    case 'side'
        Xcu = X(1,:);
        Xcl = X(end,:);
        Zcu = Z(1,:);
        Zcl = Z(end,:);
        
        Xf = ([Xcu(diff(Zcu)>1e-6) fliplr(Xcl(diff(Zcl)<1e-6))]);
        Zf = ([Zcu(diff(Zcu)>1e-6) fliplr(Zcl(diff(Zcl)<1e-6))]);
        
        Xb = ([Xcu(diff(Zcu)<1e-6) fliplr(Xcl(diff(Zcl)>1e-6))]);
        Zb = ([Zcu(diff(Zcu)<1e-6) fliplr(Zcl(diff(Zcl)>1e-6))]);
        
        [Zf,idx] = unique(Zf);
        Xf = Xf(idx);
        
        [Zb,idx] = unique(Zb);
        Xb = Xb(idx);
        
        idx = abs(diff(Xb))<obj.Length/10;
        Xb = Xb(idx);
        Zb = Zb(idx);
        
        Zle = linspace(min(Zf),max(Zf),N);
        Xle = interp1(Zf,Xf,Zle,'linear','extrap');
        
        Zte = Zle;
        Xte = interp1(Zb,Xb,Zte,'linear','extrap');
        
        X = [Xle;Xte];
        Y = ones(2,N) * obj.Position(2);
        Z = [Zle;Zte];
        
    case 'top'
        [WallThin.X,WallThin.Y,WallThin.Z] = obj.Surface.WallThin.getGeometry;
        [Nose.X,Nose.Y,Nose.Z] = obj.Surface.Nose.getGeometry;
        [Center.X,Center.Y,Center.Z] = obj.Surface.Nose.getGeometry;
        [Aft.X,Aft.Y,Aft.Z] = obj.Surface.Aft.getGeometry;
        
        CabinOutline.X = WallThin.X(3,:);
        CabinOutline.Y = WallThin.Y(3,:);
        
        
        
        % Outline of the nose
        [NoseShape.Y,index] = max(Nose.Y);
        NoseShape.X = zeros(1,length(NoseShape.Y));
        for i=1:length(NoseShape.Y);
            NoseShape.X(i) = Nose.X(index(i),i);
        end
        NoseShape.Y = fliplr(NoseShape.Y);
        NoseShape.X = fliplr(NoseShape.X);
        
        % Outline of the aft
        [AftShape.Y,index] = max(Aft.Y);
        AftShape.X = zeros(1,length(AftShape.Y));
        for i=1:length(AftShape.Y);
            AftShape.X(i) = Aft.X(index(i),i);
        end
        
        % Outline of the fuselage
        xf = [NoseShape.X/NoseShape.X(end)*CabinOutline.X(1) CabinOutline.X AftShape.X AftShape.X(end)/AftShape.X(1)*CabinOutline.X(end)];
        yf = [NoseShape.Y/NoseShape.Y(end)*CabinOutline.Y(1) CabinOutline.Y AftShape.Y/AftShape.Y(1)*CabinOutline.Y(end) 0];
        
        K = linspace(0,max(yf),N);
        
        X = zeros(1,N);
        Y = zeros(1,N);
        Z = zeros(1,N)+obj.CabinHeight/2;
        C = zeros(1,N);
        
        for i=1:N
            [xi,yi] = polyxpoly([-1e9 1e9],[K(i) K(i)],xf,yf);
            xi = unique(sort(xi));
            xi = [xi(1) xi(end)]; % in case multiple sections are found
            X(i) = xi(1);
            Y(i) = yi(1);
            C(i) = xi(end)-xi(1);
        end
        
        X = [X;X+C];
        Y = [Y;Y];
        Z = [Z;Z];
        
    otherwise
        error('Unkown direction');
end

[X,Y,Z] = obj.rotate(X,Y,Z,obj.Orientation);
[X,Y,Z] = obj.translate(X,Y,Z,obj.Position);

end

