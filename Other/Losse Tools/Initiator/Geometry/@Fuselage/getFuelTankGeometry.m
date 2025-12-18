function [X,Y,Z,faces,V] = getFuelTankGeometry(obj)
% Function to add fuel tank(s) within fuselage.
% Volume set in FuselageConfigurator run.m. Given as module input to FC
% from Class2WeightEstimation if wing can not carry all the fuel.

% TODO
% Initiator does not work with a fuel tank class yet, so only 1 tank per part.
% Therefore, only a tank behind the cabin/freight bay is created.
% To create below-the-cabin fuel tank, add fuel tank class.
if obj.FuelTank.HasTank && ~strcmp(obj.Type,'Oval')
    [Xf,Yf,Zf] = obj.getGeometry;
    [N,M] = size(Xf);
    Surface = obj.Surface.OML; % Only positive Y part
    % MainWing = obj.Aircraft.findPart('MainWing');
    % Sections = obj.Sections;

    Volume = obj.FuelTank.DesignVolume; % Volume that should be designed for.
    % Area = mean(Sections.area3); % Below-the-cabin cross section area
    % 
    % if Area>2; % Margin
    %     %% Fuel tank is created below the cabin, except at the wing.
    %     
    %     % Location of wingbox and stations to be used as fuel tank
    %     if strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'Low')
    %         x0WingBox = MainWing.Position(1)+MainWing.RootChord*MainWing.SparPositions;
    %         x = sort([Sections.x, x0WingBox]);
    %         X{1} = unique(round( x(x<=x0WingBox(1)) ,6));
    %         X{2} = unique(round( x(x>=x0WingBox(2)) ,6));
    %     else
    %         X{1} = Sections.x;
    %     end
    %     
    %     % Volume
    %     % Lambda function ( same as area3 in getSection.m, minus margins, times 2 )
    %     lambda_Area = @(r,a,y,h) (r-Margins.Hull/2)^2*a - y*((r-Margins.Hull)-(h-Margins.Cargo));
    %     Area3 = lambda_Area(Sections.r3,Sections.a3,Sections.yC,Sections.h3);
    %     CargoTank = 0;
    %     for i = 1:length(X)
    %         Areas = interp1(Sections.x,Area3,X{i},'linear','extrap');
    %         CargoTank = CargoTank + trapz(X{i},Areas);
    %     end
    %     Volume = Volume-CargoTank;
    % 
    % end
    
    
    %% Fuel tank is created behind cabin or freight bay.

    % X-station where fuel tank starts
    xStart = obj.NoseLength + obj.Cabins{1}.x(end) + obj.Controller.getSetting('DefaultFreightFraction')*obj.Length;
    X = Surface.X(1,:);
    iStart = find(Surface.X(1,:)>=xStart,1,'first');

    % Calculate cross-sectional areas (from getVolume.m)
    scale = 0.9;
    A = zeros(1,M);
    centroid = A;
    for n = 1:M
        Y = Surface.Y(:,n);
        Z = Surface.Z(:,n);
        centroid(n) = trapz(Z,Y.*Z)/trapz(Z,Y); % z-coordinate of centroid
        if isnan(centroid(n))
            centroid(n) = Z(1);
        end
        A(n) = 2*abs(trapz((Z-centroid(n))*scale,Y*scale));
    end

    % Integrate area distribution to obtain volume
    V = cumtrapz(X(iStart:end),A(iStart:end));
    Xend = interp1(V,X(iStart:end),Volume);
    iEnd = find(V>=Volume,1,'first') + iStart - 1;
    if isempty(iEnd)
        % Tank uses the entire tail length
        iEnd = M;
    end

    % Scale and write geometry
    CentroidMatrix = repmat(centroid(iStart:iEnd),N,1);
    X = Xf(:,iStart:iEnd);
    Y = Yf(:,iStart:iEnd)*scale;
    Z = (Zf(:,iStart:iEnd)-CentroidMatrix)*scale + CentroidMatrix;
    
    if iEnd~=M
        % Interpolate last stations at 'Xend', exactly sizing the tank
        Xtank = X(1,end-1:end);
        X(:,end) = interp1(Xtank',X(:,end-1:end)',Xend)';
        Y(:,end) = interp1(Xtank',Y(:,end-1:end)',Xend)';
        Z(:,end) = interp1(Xtank',Z(:,end-1:end)',Xend)';
    end

    
    % Front face
    face.X = [flip(X(1:N/2,1)), X(N/2+1:end,1)];
    face.Y = [flip(Y(1:N/2,1)), Y(N/2+1:end,1)];
    face.Z = [flip(Z(1:N/2,1)), Z(N/2+1:end,1)];
    faces{1} = face;
    % Rear face
    face.X = [flip(X(1:N/2,end)), X(N/2+1:end,end)];
    face.Y = [flip(Y(1:N/2,end)), Y(N/2+1:end,end)];
    face.Z = [flip(Z(1:N/2,end)), Z(N/2+1:end,end)];
    faces{2} = face;
    
elseif obj.FuelTank.HasTank && strcmp(obj.Type,'Oval')
    % BWB fuselage fuel tank, between cabin and wing root (inside wing fairing)
    id  = size(obj.Surface.OML.X,1)/2;
    xt = obj.Surface.OML.X(1:id,:);
    yt = obj.Surface.OML.Y(1:id,:);
    zt = obj.Surface.OML.Z(1:id,:);
    xl = obj.Surface.OML.X(id+1:end,:);
    yl = obj.Surface.OML.Y(id+1:end,:);
    zl = obj.Surface.OML.Z(id+1:end,:);
    [xt,yt,zt] = obj.translate(xt,yt,zt,obj.Position);
    [xt,yt,zt] = obj.rotate(xt,yt,zt,obj.Orientation);
    [xl,yl,zl] = obj.translate(xl,yl,zl,obj.Position);
    [xl,yl,zl] = obj.rotate(xl,yl,zl,obj.Orientation);

    
    mainWing = obj.Controller.Aircraft.findPart('MainWing');
    sparLoc = mainWing.SparLocations;
    
    [xFS,yFS,zFS] = getGeometry(mainWing.Spars(1));
    [xRS,yRS,zRS] = getGeometry(mainWing.Spars(2));
    
    mFS = diff(xFS(:,1))/diff(yFS(:,1));
    mRS = diff(xRS(:,1))/diff(yRS(:,1));
    
    intFSu = unique(intersectPlaneSurf([xFS(2),yFS(2),zFS(2)],[-1,mFS,0],xt,yt,zt),'rows','stable');
    intFSl = unique(intersectPlaneSurf([xFS(2),yFS(2),zFS(2)],[-1,mFS,0],xl,yl,zl),'rows','stable');
    intRSu = unique(intersectPlaneSurf([xRS(2),yRS(2),zRS(2)],[-1,mRS,0],xt,yt,zt),'rows','stable');
    intRSl = unique(intersectPlaneSurf([xRS(2),yRS(2),zRS(2)],[-1,mRS,0],xl,yl,zl),'rows','stable');
    
    
    d = mainWing.Position(2)-obj.Diameter/2;
    k = 0.5;
    V = 0;
    Volume = obj.FuelTank.DesignVolume; % Volume that should be designed for.

    yStart = mainWing.Position(2)-0.01;
    while V < 1.2*Volume
        yInt = linspace(yStart,yStart-k*d,10)';
        [temp] = interp1(intFSu(:,2),[intFSu(:,1) intFSu(:,3)],yInt);
        xIntFU = temp(:,1); zIntFU = temp(:,2);
        [temp] = interp1(intFSl(:,2),[intFSl(:,1) intFSl(:,3)],yInt);
        xIntFL = temp(:,1); zIntFL = temp(:,2);
        [temp] = interp1(intRSu(:,2),[intRSu(:,1) intRSu(:,3)],yInt);
        xIntRU = temp(:,1); zIntRU = temp(:,2);
        [temp] = interp1(intRSl(:,2),[intRSl(:,1) intRSl(:,3)],yInt);
        xIntRL = temp(:,1); zIntRL = temp(:,2);
        
        dzF = zIntFU-zIntFL;
        dzR = zIntRU-zIntRL;
        dx = xIntRU- xIntFU;
        secArea = 0.5*(dzF+dzR).*dx;
        
        V = 2*trapz(yStart-yInt,secArea); % *2 since fuel tank on both sides of fus
                
        Y = repmat(yInt,1,5);
        X = [xIntFU xIntRU xIntRL xIntFL xIntFU];
        Z = [zIntFU zIntRU zIntRL zIntFL zIntFU];
        
        face.X = X(1,:); face.Y = Y(1,:); face.Z = Z(1,:);
        faces{1} = face;
        face.X = X(end,:); face.Y = Y(end,:); face.Z = Z(end,:);
        faces{2} = face;
        
        if k < 0.95
            k = k+0.01;
        else
            break
        end
    end
    
    
end

if ~obj.FuelTank.HasTank || Volume == 0
    X = [];
    Y = [];
    Z = [];
    face.X = [];
    face.Y = [];
    face.Z = [];
    faces{1}=face;
end

end

