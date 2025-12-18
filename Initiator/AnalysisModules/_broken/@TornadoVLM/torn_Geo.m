function geo = torn_Geo(obj)

% Prepares geometry data for Tornado.

% Important Note: during thesis work for Canard and Three-Surface aircraft,
% the options for using the fuselage and engines in Tornado were removed. This
% choice was made due to the very poor significance of their presence in a
% lifting line method.

% This routine assings wing numbers for Tornado, the main wing is defined as Wing 1, to determine reference geometry
Wings = obj.Aircraft.findPart('AllWings');

if length(Wings) ~= 1

    boxWing = false;
    % Split BoxWingC.r

    for w = 1:length(Wings)
        if isa(Wings{w},'BoxWing')
            Wings{w}.getGeometry;
            boxWing = true;
            boxWingName = removeSpaces(Wings{w}.Name);
            [~,~,~,Components] = Wings{w}.getGeometry;
            Wings(w) = [];
            Wings = [Components Wings];
        end
    end

    % Remove double VTs and assume symmetric situation
    % Also delete pure vertical VTs
    nvt = 0;
    vtpos = [];
    for w = 1:length(Wings)
        if strcmp( Wings{w-nvt}.Type,'VerticalTail')
            if nvt > 0 && sum(all(ismember(vtpos,abs(Wings{w-nvt}.Position)),2))
                Wings(w-nvt) = [];
            end
            if all(Wings{w-nvt}.Orientation == [90 0 0]);
                Wings(w-nvt) = [];
            else
                vtpos = [vtpos; abs(Wings{w-nvt}.Position)];
                nvt = nvt + 1;
            end
        end
    end

    % First loop finds Main Wing
    n = 1;
    for w = 1:length(Wings)
        if strcmp( Wings{w}.Type,'MainWing' )
            wing(n,1)   = w;
            n           = n+1;
        end
    end


    % Second loop allocates remaining wings in order of appearance
    for w = 1:length(Wings)
        if ~strcmp( Wings{w}.Type,'MainWing' )
            wing(n,1)   = w;
            n           = n+1;
        end
    end
    
else
    % This works ONLY for aircraft with ONE wing
    wing = 1;    
    w = wing(end);
    Wings = [];
    Wings{1} = ActualWing;    
end
    





% VERIFY: Add option for Vertical Tail switch on/off?



%% Tornado GEO

% nwing - Scalar, number of wings
nwing       = length(wing(:,1));

nelem = arrayfun(@(w) length(Wings{w}.Sections)-1, 1:length(wing(:,1)));

symetric    = zeros(1,nwing);
startx     	= zeros(1,nwing);
starty      = zeros(1,nwing);
startz      = zeros(1,nwing);
c           = zeros(1,nwing);
meshtype   	= zeros(1,max(nelem));
nx          = zeros(nwing,max(nelem));
ny          = zeros(nwing,max(nelem));
TW          = zeros(nwing,max(nelem),2);
dihed       = zeros(nwing,max(nelem));
b           = zeros(nwing,max(nelem));
T           = zeros(nwing,max(nelem));
SW          = zeros(nwing,max(nelem));
quadX       = zeros(nwing,4,max(nelem));
quadY       = zeros(nwing,4,max(nelem));
quadZ       = zeros(nwing,4,max(nelem));
startpoint  = zeros(nwing,max(nelem));
endpoint    = zeros(nwing,max(nelem));
foil        = cell(nwing,nelem(max(w)),2);

for w = 1:length(wing(:,1))
    
    % symetric
    symetric(w) = 1; % Assume symmetric, otherwise tornado will not work (FIXME)
    %     symetric(w) = Wings{w}.Symmetric;
    

    % nelem - Vector (number of wings), number of partitions per wing.
        nelem(w)  	= length( Wings{w}.Tapers );
    
    
    % startx - Vector (number of wings) showing apex x-coordinate of each wing.
    startx(w)   = Wings{w}.Position(1);
    
    
    % starty - Vector (number of wings) showing apex y-coordinate of each wing.
    starty(w)   = Wings{w}.Position(2);
    
    
    % startz - Vector (number of wings) showing apex z-coordinate of each wing.
    startz(w)   = Wings{w}.Position(3);
    
    
    % c - Vector (number of wings), root chord of each wing.
    c(w)    	= Wings{w}.RootChord;
    
    
    % foil - Matrix (number of wings x number of partitions x 2) showing inner and outer airfoil of each partition, inner first.
    Foils       = obj.tornadoFoils(Wings{w});
    for j = 1:nelem(w)
        foil{w,j,1} = Foils{j,1};                                        	% inner airfoil
        foil{w,j,2} = Foils{j,2};                                           % outer airfoil
    end
    
    
    
    % meshtype - Type of spanwise meshing for Tornado (linear, cosine or inverse tangent)
    settings    = obj.getGridSettings;
    if boxWing
        settings.FrontWing = settings.(boxWingName);
        settings.RearWing = settings.(boxWingName);
        settings.(strcat(boxWingName,'Connector')) = settings.(boxWingName);
    end
    
    MeshType    = settings.(removeSpaces(Wings{w}.Name)).meshType;
    MeshType    = lower(MeshType);
    
    if      strcmp( MeshType , 'linear' )
        meshtype(w,:) = 1;
    elseif  strcmp( MeshType , 'cosine' )
        meshtype(w,:) = 2;
    elseif  strcmp( MeshType , 'invtangent' )
        meshtype(w,:) = 3;
    end
    
    
    % startpoint, endpoint - Spanwise panelling start- and endpoints
    SecPos	= Wings{w}.SectionPositions;
    
    if symetric(w)
        totalSpan = Wings{w}.Span/2;
    else
        totalSpan = Wings{w}.Span;
    end
    for j = 1:nelem(w)
        startpoint(w,j)	= SecPos(j);
        endpoint(w,j)   = SecPos(j+1);
    end
    
    
    
    % nx - Matrix (number of wings x number of partitions) showing number of panels chordwise.
    for j = 1:nelem(w)
        nx(w,j) = settings.(removeSpaces(Wings{w}.Name)).NX;
    end
    
    
    
    % ny - Matrix (number of wings x number of partitions) showing of number of panels spanwise.
    NY          = settings.(removeSpaces(Wings{w}.Name)).NY;                % Total number of spanwise panels
    
    if      meshtype(w) == 1                                                % Linear distribution
        SecGrid = SecPos;
        
    elseif  meshtype(w) == 2                                                % Cosine distribution
        SecGrid = 2/pi*asin(SecPos);
        
    elseif  meshtype(w) == 3                                                % Inverse tangent distribution
        SecGrid = tan(SecPos*atan(pi))/pi;
        
    end
    
    %     ny(w,:)     = diff(round(SecGrid*NY));                                  % Distributes spanwise panels over wing sections
    for j = 1:nelem(w)
        temp = diff(round(SecGrid*NY));
        ny(w,j)    = temp(j);
        if ny(w,j) == 0 % Constraint for ny to be at least 1
            ny(w,j) = 1;
        end
    end
    
    
    
    
    % TW - Matrix (number of wings x number of partitions x 2) showing inner and outer twist of each partition, inner first.
    twists = Wings{w}.Twists;
    for j = 1:nelem(w)
        TW(w,j,1) = twists(j);
        TW(w,j,2) = twists(j+1);
    end
    
    
    % dihed - Matrix (number of wings x number of partitions) showing dihedral of each parition.
    %     dihed(w,:)  = Wings{w}.Dihedrals * pi/180;
    for j = 1:nelem(w)
        dihed(w,j)  = Wings{w}.Dihedrals(j) * pi/180;
    end
    
    
    % b - Matrix (number of wings x number of partitions) showing span of each partition.
    %     b(w,:)      = diff( Wings{w}.SectionPositions .* Wings{w}.Span );
    for j = 1:nelem(w)
        bint        = diff( SecPos * totalSpan );
        b(w,j)      = bint(j);
    end
    
    
    % T - Matrix (number of wings x number of partitions) showing taper of each partition.
    %     T(w,:)      = Wings{w}.Tapers;
    for j = 1:nelem(w)
        T(w,j)      = Wings{w}.Tapers(j);
    end
    
    
    % SW - Matrix (number of wings x number of partitions) showing sweep of each partition.
    %     SW(w,:)     = Wings{w}.Sweeps * pi/180;
    sweeps = Wings{w}.Sweeps(0.25);
    for j = 1:nelem(w)
        SW(w,j)     = sweeps(j) * pi/180;
    end
    
    
    
    % quadX, quadY, quadZ - trapezoidal wing panels corner points, to bypass faulty Tornado geometry buildup.
    [X,Y,Z]     = Wings{w}.outerPoints;
    
    for j = 1:nelem(w)
        quadX(w,:,j) = [ X(1,j)  X(1,j+1)  X(2,j+1)  X(2,j) ];
        quadY(w,:,j) = [ Y(1,j)  Y(1,j+1)  Y(2,j+1)  Y(2,j) ];
        quadZ(w,:,j) = [ Z(1,j)  Z(1,j+1)  Z(2,j+1)  Z(2,j) ];
    end
    
    
    
end


% Place in loop if used! - flapping in Tornado is not very solid, unless entire span is flapped
flapped             = zeros(nwing,max(nelem));                              % flapped   - Matrix (number of wings x number of partitions) showing if partition is flapped.
fc                  = zeros(nwing,max(nelem));                              % fc        - Matrix (number of wings x number of partitions) showing flap chord in parts of partitions chord.
fnx                 = zeros(nwing,max(nelem));                          	% fnx       - Matrix (number of wings x number of partitions) showing number of panels chordwise on each flap.
fsym             	=  ones(nwing,max(nelem));                           	% fsym      - Matrix (number of wings x number of partitions) showing if flaps deflect symmetrically.
flap_vector         = zeros(nwing,max(nelem));                           	% flap_vector
ref_point           = [0 0 0];                                           	% ref_point


% Example of flap use:
% flapped(2,1)          = 1;                                                % Boolean for flaps option
% fc(2,1)               = 0.3;                                              % Size of flap [% chord]
% fnx(2,1)              = 2;                                                % Panels on flap, in addition to nx
% %fsym(2,1)            = 1                                                 % Boolean for flap symmetry
% flap_vector(2,1)  	= -9*pi/180                                         % Flap deflection [rad]





% Indexing of wing parts and their symmetrical mirrors, for efficient programming in Tornado
k           = 1;
counter     = 1;
for i = 1:nwing
    for j = 1:nelem(i)
        
        try
            if mirror_index(k-1,2)
                counter         = mirror_index(k-1,2)   + 1;
            else
                counter         = main_index(k-1,2) + 1;
            end
        end
        
        main_index(k,1)         = counter;                                                              % first index of wing element
        main_index(k,2)         = main_index(k,1)   + ( nx(i,j) + fnx(i,j) ) * ny(i,j) - 1;              % last index
        
        if symetric(i)
            mirror_index(k,1)   = main_index(k,2) + 1;
            mirror_index(k,2)   = mirror_index(k,1) + ( nx(i,j) + fnx(i,j) ) * ny(i,j) - 1;
            
        else
            mirror_index(k,1)   = 0;
            mirror_index(k,2)   = 0;
            
        end
        
        k = k + 1;
    end
end





% Loading everything into the geo structure
geo.nwing           = nwing;
geo.nelem           = nelem;
geo.ref_point       = ref_point;
geo.symetric        = symetric;
geo.startx          = startx;
geo.starty          = starty;
geo.startz          = startz;
geo.c               = c;
geo.foil            = foil;
geo.nx              = nx;
geo.TW              = TW;
geo.dihed           = dihed;
geo.ny              = ny;
geo.b               = b;
geo.T               = T;
geo.SW              = SW;
geo.flapped         = flapped;
geo.fc              = fc;
geo.fnx             = fnx;
geo.fsym            = fsym;
geo.flap_vector     = flap_vector;
geo.CG              = [0 0 0];
geo.meshtype        = meshtype;

%Added
geo.wing_index          = sum( ( nx + fnx ) .* ny , 2 ) .* ( symetric + 1 )';
geo.main_index          = main_index;
geo.mirror_index        = mirror_index;

geo.quadX               = quadX;
geo.quadY               = quadY;
geo.quadZ               = quadZ;
geo.startpoint          = startpoint;
geo.endpoint            = endpoint;

obj.Aero.Tornado.nwing  = wing;
obj.Aero.Tornado.geo 	= geo;


end
