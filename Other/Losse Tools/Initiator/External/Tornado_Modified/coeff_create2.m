function [results] = coeff_create2(results,lattice,state,ref,geo)  

% Coefficient creator: Essential function for TORNADO						

% Computes aerodynamic coefficients			

% Author:	Tomas Melin, KTH, Department of Aeronautical and Vehicle Engineering, copyright 2003											

% CONTEXT:      Subsidary function for TORNADO					
% Called by:	solverloop											
% Calls:		MATLAB standard functions																			
% Loads:																
% Saves: 												
% Input: 			
% Output:       forces moments coefficients							

delta               = config('delta');

results.delta       = delta;

q                   = 0.5 * state.rho * state.AS ^ 2;                       % Calculating dynamic pressure for coefficient calculation		
[a b void]          = size( results.F );

 normal_force       = zeros(1,a);
dnormal_force       = zeros(1,a);

for s=1:a
	 normal_force(s) = squeeze( results.F(s,1,:) )' * lattice.N(s,:)' ;
    dnormal_force(s) = squeeze( results.F(s,2,:) )' * lattice.N(s,:)' ;
end

panel_area          = tarea( lattice.XYZ );
results.panel_area  = panel_area;

 stat_press         =  normal_force ./ panel_area;                          % Delta pressure, top/bottom
dstat_press         = dnormal_force ./ panel_area;

 cp                 = ((  stat_press ) ./ (q))';
dcp                 = (( dstat_press ) ./ (q))';

results.cp          = cp;
results.cp_a        = ( dcp - cp ) ./ delta;

results.panel_area  = panel_area;
results.XYZ         = lattice.XYZ;

F                   = results.F;
FORCE               = results.FORCE;
MOMENTS             = results.MOMENTS;

CX                  = results.FORCE(:,:,1) / (q*ref.S_ref);
CY                  = results.FORCE(:,:,2) / (q*ref.S_ref);
CZ                  = results.FORCE(:,:,3) / (q*ref.S_ref);

B2WTransform        = [ cos(state.betha)*cos(state.alpha),        -sin(state.betha),          cos(state.betha)*sin(state.alpha) ;...
                        cos(state.alpha)*sin(state.betha),         cos(state.betha),          sin(state.betha)*sin(state.alpha) ;...
                                        -sin(state.alpha),                        0,                           cos(state.alpha)];
                             


lemma               = zeros( size( squeeze( results.FORCE )));
for i=1:b                          
    lemma(i,:)      = B2WTransform * squeeze( results.FORCE(:,i,:) );
end

D                   = lemma(:,1)';
C                   = lemma(:,2)';
L                   = lemma(:,3)';

CL                  = L / ( q * ref.S_ref );
CD                  = D / ( q * ref.S_ref );
CC                  = C / ( q * ref.S_ref );

Cl                  = results.MOMENTS(1,:,1) / ( q * ref.S_ref * ref.b_ref );
Cm                  = results.MOMENTS(1,:,2) / ( q * ref.S_ref * ref.C_mac );
Cn                  = results.MOMENTS(1,:,3) / ( q * ref.S_ref * ref.b_ref );

% Setting output
results.L           = L(1);
results.D           = D(1);
results.C           = C(1);

results.CX          = CX(:,1);
results.CY          = CY(:,1);
results.CZ          = CZ(:,1);
results.CL          = CL(:,1);
results.CD          = CD(:,1);
results.CC          = CC(:,1);
results.Cl          = Cl(:,1);
results.Cm          = Cm(:,1);
results.Cn          = Cn(:,1);

results.F           = squeeze( results.F(:,1,:) );
results.M           = squeeze( results.M(:,1,:) );

results.FORCE       = squeeze( results.FORCE(:,1,:)     );
results.MOMENTS     = squeeze( results.MOMENTS(:,1,:)   );


% Finite difference and reference correction for stability derivatives
fac1                = ref.b_ref / ( 2 * state.AS );
fac2                = ref.C_mac / ( 2 * state.AS );

% Differentiating
dCX                 = ( CX - CX(:,1) ) ./ delta;
dCY                 = ( CY - CY(:,1) ) ./ delta;
dCZ                 = ( CZ - CZ(:,1) ) ./ delta;

dCL                 = ( CL - CL(:,1) ) ./ delta;
dCD                 = ( CD - CD(:,1) ) ./ delta;
dCC                 = ( CC - CC(:,1) ) ./ delta;

dCl                 = ( Cl - Cl(:,1) ) ./ delta;
dCm                 = ( Cm - Cm(:,1) ) ./ delta;
dCn                 = ( Cn - Cn(:,1) ) ./ delta;


%Added
dF                  = zeros( size(F)       );
dFORCE              = zeros( size(FORCE)   );
dMOMENTS            = zeros( size(MOMENTS) );

for i=1:size(F,2)
    dF(:,i,:)       = ( F(:,i,:)       - F(:,1,:) )       ./ delta;
    dFORCE(:,i,:)   = ( FORCE(:,i,:)   - FORCE(:,1,:) )   ./ delta;
    dMOMENTS(:,i,:) = ( MOMENTS(:,i,:) - MOMENTS(:,1,:) ) ./ delta;
end

results.dF          = F(:,2,:);         % Forces for finite difference wrt angle of attack

results.FORCE_a     = dFORCE(:,2,:);
results.MOMENTS_a   = dMOMENTS(:,2,:);
%

% Angle of attack derivatives
results.CL_a            = dCL(2);
results.CD_a            = dCD(2);
results.CC_a            = dCC(2);
results.CX_a            = dCX(2);
results.CY_a            = dCY(2);
results.CZ_a            = dCZ(2);
results.Cl_a            = dCl(2);
results.Cm_a            = dCm(2);
results.Cn_a            = dCn(2);

% Yaw derivatives
results.CL_b            = dCL(3);
results.CD_b            = dCD(3);
results.CC_b            = dCC(3);
results.CX_b            = dCX(3);
results.CY_b            = dCY(3);
results.CZ_b            = dCZ(3);
results.Cl_b            = dCl(3);
results.Cm_b            = dCm(3);
results.Cn_b            = dCn(3);
% 
% % Roll rate derivatives
% results.CL_P            = dCL(4) / fac1;
% results.CD_P            = dCD(4) / fac1;
% results.CC_P            = dCC(4) / fac1;
% results.CX_P            = dCX(4) / fac1;
% results.CY_P            = dCY(4) / fac1;
% results.CZ_P            = dCZ(4) / fac1;
% results.Cl_P            = dCl(4) / fac1;
% results.Cm_P            = dCm(4) / fac1;
% results.Cn_P            = dCn(4) / fac1;
% 
% % Pitch rate derivatives
% results.CL_Q            = dCL(5) / fac2;
% results.CD_Q            = dCD(5) / fac2;
% results.CC_Q            = dCC(5) / fac2;
% results.CX_Q            = dCX(5) / fac2;
% results.CY_Q            = dCY(5) / fac2;
% results.CZ_Q            = dCZ(5) / fac2;
% results.Cl_Q            = dCl(5) / fac2;
% results.Cm_Q            = dCm(5) / fac2;
% results.Cn_Q            = dCn(5) / fac2;
% 
% % Yaw rate derivatives
% results.CL_R        	= dCL(6) / fac1;
% results.CD_R            = dCD(6) / fac1;
% results.CC_R            = dCC(6) / fac1;
% results.CX_R            = dCX(6) / fac1;
% results.CY_R            = dCY(6) / fac1;
% results.CZ_R            = dCZ(6) / fac1;
% results.Cl_R            = dCl(6) / fac1;
% results.Cm_R            = dCm(6) / fac1;
% results.Cn_R            = dCn(6) / fac1;
% 
% % ??
% try
%     results.CL_d        = dCL(7:end);
%     results.CD_d        = dCD(7:end);
%     results.CC_d    	= dCC(7:end);
%     results.CX_d    	= dCX(7:end);
%     results.CY_d      	= dCY(7:end);
%     results.CZ_d      	= dCZ(7:end);
%     results.Cl_d        = dCl(7:end);
%     results.Cm_d        = dCm(7:end);
%     results.Cn_d        = dCn(7:end);
% end


[results]               = spanload6(results,geo,lattice,state);

% Finds lift & drag coefficients per wing
 CL_wings               = full( sum( results.Lift2  ) )' ./ ( q * ref.S_wings );
dCL_wings               = full( sum( results.dLift2 ) )' ./ ( q * ref.S_wings );
CL_wings_a              = ( dCL_wings - CL_wings ) ./ delta;

% Coefficients per wing
results.CL_wings        = CL_wings;
results.CL_wings_a      = CL_wings_a;

% Neutral point
results.dX_NP           = - results.Cm_a / results.CZ_a * ref.C_mac;
results.X_NP            = geo.ref_point(1) + results.dX_NP;
results.NP              = [ results.X_NP 0 0 ];



end






%% Function to find spanwise loading
function [results]=spanload6(results,geo,lattice,state)

%	CONFIG: Basic computation function	 	

%	Computes the spanload (force/meter) for all wings

%   Author: Tomas Melin, KTH, Department of Aeronautics, copyright 2002		

%	Context:    Auxillary function for TORNADO
%	Called by:  TORNADO SOlverloop        
%	Calls:      None								
%	Loads:      None					
%	Generates:	force per meter array 
%     			(ystations X wings)			
%               Ystation array

%	Revision history post alfa 1.0	
%       2007-02-14  
%           rho moved to state 
%       2002-05-02
%           input var T (taper) added to get local chords.
%           input var AS (airspeed) added 
%           local chord computation function call added


B2WTransform = [ cos(state.betha)*cos(state.alpha),        -sin(state.betha),          cos(state.betha)*sin(state.alpha) ;...
                 cos(state.alpha)*sin(state.betha),         cos(state.betha),          sin(state.betha)*sin(state.alpha) ;...
                                 -sin(state.alpha),                        0,                           cos(state.alpha)];


noofpanels  = sum((( geo.nx + geo.fnx ) .* geo.ny ),2) .* ( geo.symetric' + 1 );    %number of panels in total (symmetry disregarded)			

lemma       = size( results.F );
lemma2      = size( geo.b     );

corry       = [];
corrz       = [];

for i=1:lemma2(1)
   corry    = [ corry ; ones(noofpanels(i),1) * geo.starty(i) ];
   corrz    = [ corrz ; ones(noofpanels(i),1) * geo.startz(i) ];
end

%Preallocation
 forceMagn  = zeros( 1, lemma(1) );
dforceMagn  = zeros( 1, lemma(1) );
 forceLift  = zeros( 1, lemma(1) );
dforceLift  = zeros( 1, lemma(1) );
 forceDrag  = zeros( 1, lemma(1) );
dforceDrag  = zeros( 1, lemma(1) );
 lemma4     = zeros( lemma );
dlemma4     = zeros( lemma );

for i=1:lemma(1)

     forceMagn(i)   = -results.F(i,:)  * lattice.N(i,:)';                           %Force magnitude (3Dvector -> scalar) aligned with panel normals
    dforceMagn(i)   = -results.dF(i,:) * lattice.N(i,:)';
    
     lemma4(i,:)    = B2WTransform * results.F(i,:)'; 
    dlemma4(i,:)    = B2WTransform * results.dF(i,:)'; 
    
	 forceLift(i)   =  lemma4(i,3); 
    dforceLift(i)   = dlemma4(i,3);
	
     forceDrag(i)   =  lemma4(i,1);
    dforceDrag(i)   = dlemma4(i,1);
    
end

A1      = (( lattice.XYZ(:,1,:) - lattice.XYZ(:,2,:) ));
p_span  = sqrt( A1(:,:,2) .^2 + A1(:,:,3) .^2 );                                    %Span of each panel

p_mid   = (  lattice.XYZ(:,1,:) + lattice.XYZ(:,2,:) ) / 2;                         %Midpoint of each panel
p_mid_r = sqrt((( p_mid(:,:,2) - corry ).^2 + ( p_mid(:,:,3) - corrz ).^2 ));       %Radius from centerline to midpoint

 FPM    = forceMagn'  ./ p_span;                        % Force per meter on each panel.
dFPM    = dforceMagn' ./ p_span;

%Added
 LPM    =  forceLift' ./ p_span;                    	% Lift on each panel.
dLPM    = dforceLift' ./ p_span;

knx     = geo.nx  + geo.fnx;                            % Corrected number of panel in x-direction
lemma   = size(geo.b);

p  = [];
p2 = [];
for i=1:lemma(1)
    for j=1:lemma(2)
        
        a = knx(i,j) .* ones( geo.ny(i,j) , 1 );        % Computing # x-stations to add to each y-station
        c = ones( geo.ny(i,j) , 1 );                    % Sign vector for y station. !!TROUBLE HERE!!
        
        if geo.symetric(i);
            a = [ a ;  a ];                             % Doubling if wing is symmetric.
            c = [ c ; -c ];
        end
        
        p   = [ p  ; a ];
        p2  = [ p2 ; c ];
    end
end

lemma3      = size(p,1);                                    % Total number of ystations for all wings;

SF          = zeros( 1 , lemma3 );
dSF         = zeros( 1 , lemma3 );
LF          = zeros( 1 , lemma3 );
dLF         = zeros( 1 , lemma3 );
R           = zeros( 1 , lemma3 );
strip_span  = zeros( 1 , lemma3 );

for i=1:lemma3
    
    % Normal force
    SF(i)       = sum(FPM(1:p(i)));                         % Moving beginning of FPM into SF
    FPM         = FPM(p(i)+1:end);                          % Removing beginning of FPM
    dSF(i)      = sum(dFPM(1:p(i)));                         
    dFPM        = dFPM(p(i)+1:end);                          
    
    % Lift
    LF(i)       = sum(LPM(1:p(i)));                         
    LPM         = LPM(p(i)+1:end);    
    dLF(i)      = sum(dLPM(1:p(i)));                         
    dLPM        = dLPM(p(i)+1:end);                         
    
    R(i)        = sum(p_mid_r(1:p(i)))/p(i);                
    p_mid_r     = p_mid_r(p(i)+1:end);                      
    
    strip_span(i) = p_span(1);
    p_span        = p_span(p(i)+1:end);

end

ystation    = R .* p2';                                    % Fixing signs on negative symmetric half.

lc          = fLocal_chord2(geo,lattice);                  % Local chord computation

%%% Sorting algorithm to couple force per meter (fpm) value with corresponding y-station
 SF3        = 2 *  LF ./ ( state.rho * state.AS ^2 * lc );
dSF3        = 2 * dLF ./ ( state.rho * state.AS ^2 * lc );

kny         = sum( geo.ny,2 ) .* ( geo.symetric + 1 )';         % Corrected number of spanwise strips per wing

%Preallocation - seems to make little difference
% n           = max(kny);
% m           = geo.nwing;
% ys          = zeros( n , m );
% order       = zeros( n , m );
% fpm         = zeros( n , m );
% dfpm        = zeros( n , m );
% clpm        = zeros( n , m );
% dclpm       = zeros( n , m );
% lpm         = zeros( n , m );
% dlpm        = zeros( n , m );
% strip_span3 = zeros( n , m );
% lc3         = zeros( n , m );
for i=1:geo.nwing
        
     SF2 = (  SF(1:kny(i) ))';     	%Normal force
    dSF2 = ( dSF(1:kny(i) ))';
    
     LF2 = (  LF(1:kny(i) ))';     	%Lift
    dLF2 = ( dLF(1:kny(i) ))';     
    
     SF4 = (  SF3(1:kny(i) ))';    	%C_l
    dSF4 = ( dSF3(1:kny(i) ))';    	
    
    %Removing beginning
     SF  =  SF(kny(i)+1:end);
    dSF  = dSF(kny(i)+1:end);
     LF  =  LF(kny(i)+1:end);
    dLF  = dLF(kny(i)+1:end);
     SF3 =  SF3(kny(i)+1:end);
    dSF3 = dSF3(kny(i)+1:end);
    
    [ystat Or]          = sort(( ystation(1:kny(i)) )');
    ys(1:kny(i),i)      = ystat;
    
    ystation            = ystation(kny(i)+1:end);
    order(1:kny(i),i)   = Or;
    
     fpm(1:kny(i),i)    =  SF2(Or);
    dfpm(1:kny(i),i)    = dSF2(Or);
    
     clpm(1:kny(i),i)   =  SF4(Or);
    dclpm(1:kny(i),i)   = dSF4(Or);
    
     lpm(1:kny(i),i)    =  LF2(Or);
    dlpm(1:kny(i),i)    = dLF2(Or);
    
    %Some help functions, remove if necceasry
    strip_span2             = (strip_span(1:kny(i)))';
    strip_span              = strip_span(kny(i)+1:end);
    strip_span3(1:kny(i),i) = strip_span2(Or);
    
    lc2                     = (lc(1:kny(i)))';
    lc                      = lc(kny(i)+1:end);
    lc3(1:kny(i),i)         = lc2(Or);
    
end

results.ystation        = sparse(ys);

results.ForcePerMeter   = sparse(fpm);
results.dForcePerMeter  = sparse(dfpm);

results.CL_local        = sparse(clpm);
results.dCL_local       = sparse(dclpm);

results.Lift            = sparse(lpm);                                      % Lift distribution

results.Lift2        	= sparse( lpm.*strip_span3);                        % Lift force per spanwise panel     
results.dLift2      	= sparse(dlpm.*strip_span3);                        % delta

end



%% Function to determine the area per panel
function [ panel_area ] = tarea( XYZ )

% Tarea: Subsidary function for TORNADO					   

% Calculates the area of each panel								

% Author:	Tomas Melin, KTH, Department of Aeronautics, Copyright 2000											

% CONTEXT:      Subsidaty function for TORNADO					
% Called by:	coeff_create
% Calls:		MATLAB 5.2 std fcns								
% Loads:        none


a           = size(XYZ,1);
panel_area  = zeros(1,a);
for i=1:a
    p1  = [ XYZ(i,1,1) XYZ(i,1,2) XYZ(i,1,3) ];     %sets up the vectors
    p2  = [ XYZ(i,2,1) XYZ(i,2,2) XYZ(i,2,3) ];     %to the corners of the
    p3  = [ XYZ(i,3,1) XYZ(i,3,2) XYZ(i,3,3) ];     %panel.
    p4  = [ XYZ(i,4,1) XYZ(i,4,2) XYZ(i,4,3) ];
    
    a   = p2 - p1;                                  %sets up the edge vectors
    b   = p4 - p1;
    c   = p2 - p3;
    d   = p4 - p3;
    
    ar1 = norm( cross(b,a) ) / 2;                   %calculates the cross product of
    ar2 = norm( cross(c,d) ) / 2;                   %two diagonal corners
    
    panel_area(i)   = ar1 + ar2 ;               	%Sums up the product to make the
end                                                 %Area

end




%% Function to determine local chord
function[lc]=fLocal_chord2(geo,lattice)

%	Geometry function 						 			 	

%	Computes the Local chord at each collocation point row.

%  Author: Tomas Melin, KTH, Department of Aeronautics, copyright 2002				

%	Context:    Auxillary function for TORNADO
%	Called by:  TORNADO spanload            
%	Calls:      None									
%	Loads:      None									
%	Generates:	Local chord vector lc, same order as colloc, N, and the others


[ indx1 indx2 ] = size(geo.b);

CHORDS = zeros(indx1,indx2+1);
for s = 1:indx1;                                    %Looping over wings
    CHORDS(s,1) = geo.c(s);                         %calculating chords of first element
end

for s=1:indx1                                       %Looping over wings
    for t=1:indx2                                   %Looping over partitions
        CHORDS(s,t+1) = CHORDS(s,t) * geo.T(s,t);	%calculating element root-chord
    end
end

lc = [];                                                                            %Local chord vector.

panelchords1 = sqrt( sum(( lattice.XYZ(:,1,:) - lattice.XYZ(:,4,:)) .^2 , 3 ));     %inboard
panelchords2 = sqrt( sum(( lattice.XYZ(:,2,:) - lattice.XYZ(:,3,:)) .^2 , 3 ));     %outboard
panelchords3 = ( panelchords1 + panelchords2 ) / 2;                                 %Chord of each panel, CAUTION this is really camber line length, so not really chord for very cambered profiles

for i = 1:indx1;                                        %Wing
    for j = 1:indx2;                                    %Partition
        
        lemma = [];                                     %local chord lemma vector.
        chordwisepanels = geo.nx(i,j) + geo.fnx(i,j);  	%number of panels chordwise on
        
        for k = 1:geo.ny(i,j)                           %loop over panel strips.
            if geo.ny(i,j) ~= 0
                lemma        = [ lemma  sum( panelchords3( 1:chordwisepanels )) ];
                panelchords3 = panelchords3(( chordwisepanels+1):end );
            end
        end
        
        if geo.symetric(i)==1                           %symmetric wings got two sides
            lc               = [ lc lemma lemma ];
            panelchords3     = panelchords3((chordwisepanels*geo.ny(i,j)+1):end);
        else
            lc               = [ lc lemma ];
        end
        
    end
end

end


   