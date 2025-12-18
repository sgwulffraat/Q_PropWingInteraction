function [results,lattice] = solver9(results,state,geo,lattice,~,wake)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Copyright (C) 1999, 2007 Tomas Melin
%
% This file is part of Tornado
%
% Tornado is free software; you can redistribute it and/or
% modify it under the terms of the GNU General Public
% License as published by the Free Software Foundation;
% either version 2, or (at your option) any later version.
%
% Tornado is distributed in the hope that it will be useful,
% but WITHOUT ANY WARRANTY; without even the implied
% warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR
% PURPOSE.  See the GNU General Public License for more
% details.
%
% You should have received a copy of the GNU General Public
% License along with Tornado; see the file GNU GENERAL 
% PUBLIC LICENSE.TXT.  If not, write to the Free Software 
% Foundation, 59 Temple Place -Suite 330, Boston, MA
% 02111-1307, USA.
%
% usage: [RESULTS] = solver8(results,state,geo,lattice,ref)
%
% This function computes forces and moments on each panel.
% Inputs are coordinades for old resluts, collocationpoints, 
%   vorticies and Normals, reference area and chord
%
% Example:
%
%   [results]=solver8(results,state,geo,lattice,ref);
%
% Calls:
%           Setboundary    
%
% Author: Tomas Melin <melin@kth.se>
% Keywords: Tornado core function
%
% Revision History:
%   Bristol,  2007 06 27:  Addition of new header. TM.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

[a vor_length ~]        = size(lattice.VORTEX);                                 %extracting number of sections in "horseshoes"


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Setting up right hand side %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

rhs                     = setboundary5(lattice,state,geo,wake);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%Solving for rhs           %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%

for n = 1:wake.loops+1
    
    w2                  = fastdw(lattice,state,geo,0,wake,n);
    
    results.dwcond      = cond(w2);
    
    gamma               = w2 \ rhs;
    
    [lgam nofderiv]     = size(gamma);

    % Compressibility correction on circulation distribution
    % (This correction is saved into the results and taken to Trefftz drag analysis for correct drag estimation)
    corrV               = gamma_compr(state,geo,nofderiv);
    gamma               = gamma .* corrV;
    %%%    
    
    b1                  = vor_length / 2;
    
    p1(:,:)             = lattice.VORTEX(:,b1,:);                               % Calculating panel vortex midpoint to use as a force locus
    p2(:,:)             = lattice.VORTEX(:,b1+1,:);
    lattice.LOCUS(:,:)  = ( p1 + p2 ) ./ 2;                                     % LOCAL control point, vortex midpoint.

    [w3 DW lattice]   	= fastdw(lattice,state,geo,gamma,wake,n);              	%Calculating downwash on vorticies
    
end

c3                  = lattice.COLLOC - ones( size( lattice.COLLOC,1 ) ,1 ) * geo.ref_point;

DWX                 = DW(:,:,1);
DWY                 = DW(:,:,2);
DWZ                 = DW(:,:,3);

le                  = ( p2 - p1 );                                          %Vortex span vector

Lle                 = sqrt(sum(le.^2,2));
lehat(:,1)          = le(:,1) ./ Lle;
lehat(:,2)          = le(:,2) ./ Lle;
lehat(:,3)          = le(:,3) ./ Lle;

IW                  = zeros( lgam , nofderiv , 3 );
Wind                = zeros( a , 3 );
Rot                 = zeros( a , 3 );
Fprim               = zeros( lgam , nofderiv , 3 );
F                   = zeros( lgam , nofderiv , 3 );


for j = 1:nofderiv    
    
    IW(:,j,1)       = DWX * gamma(:,j);
    IW(:,j,2)       = DWY * gamma(:,j);
    IW(:,j,3)       = DWZ * gamma(:,j);
    
    G(:,1)          = gamma(:,j) .* lehat(:,1);                             %Aligning vorticity along panel vortex
    G(:,2)          = gamma(:,j) .* lehat(:,2);
    G(:,3)          = gamma(:,j) .* lehat(:,3);
    
    wind1           = state.AS * ([cos(state.alpha)*cos(state.betha) -cos(state.alpha)*sin(state.betha) sin(state.alpha)]);     %Aligning with wind
    
    for i=1:a
        Wind(i,:)   = wind1 - squeeze(IW(i,j,:))';
        Rot(i,:)    = cross(( lattice.COLLOC(i,:) - geo.CG ) , [ state.P state.Q state.R ]);    %Calculating rotations
    end                                            %^^^^^^^---new stuff in T131                 %Thanks Luca for pointing out the error here
    
    Wind            = Wind + Rot;                                           %Adding rotations
    
    Fprim(:,j,:)    = state.rho*cross(Wind,G);                              %Force per unit length
     
    F(:,j,1)        = Fprim(:,j,1) .* Lle;                                  %Force per panel
    F(:,j,2)        = Fprim(:,j,2) .* Lle;
    F(:,j,3)        = Fprim(:,j,3) .* Lle;
    
    C3(:,:,1)       = c3(:,1) * ones(1,nofderiv);
    C3(:,:,2)       = c3(:,2) * ones(1,nofderiv);
    C3(:,:,3)       = c3(:,3) * ones(1,nofderiv);
    
end


results.F           = F;
results.FORCE       = sum(F,1);                                             %Total force
M                   = cross(C3,F,3);                                    	%Moments per panel
results.M           = M;
results.MOMENTS     = sum(M,1);                                             %Summing up moments	
results.gamma       = gamma;

end









%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%
% NEW DOWNWASH FUNCTION
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function[dw,DW,lattice] = fastdw(lattice,state,geo,gamma,wake,nloop)


% Check if circulation distribution is an input
if gamma ~= 0;
    check = 1;
    CONTROLPOINTS   = lattice.LOCUS;
else
    check = 0;
    CONTROLPOINTS   = lattice.COLLOC;
end

vsize               = size(lattice.VORTEX,2);

psize               = size(CONTROLPOINTS,1);

lemma               = ones(1,psize);

V_inf               = state.AS * ([cos(state.alpha)*cos(state.betha) -cos(state.alpha)*sin(state.betha) sin(state.alpha)]);

U_inf           	= V_inf(1);

% Compressibility correction matrix
corrM               = dw_compr(state,geo,psize);


% Prandtl-Glauert compressibility correction
if  state.pgcorr == 1
    freestream          = state.AS * ([cos(state.alpha)*cos(state.betha) -cos(state.alpha)*sin(state.betha) sin(state.alpha)]);
    normfreestream      = freestream / norm(freestream);
    coordcorr           = [1 1 1] + ( state.PG - 1 ) * normfreestream;
else
    coordcorr           = [1 1 1];
end


% Basic test for planar symmetry (not exclusive, non-symmetrical vertical tail may still be planarly symmetric)
% Also: Yaw angle = Roll rate = Yaw rate = 0
if all(geo.symetric) && all(all(geo.fsym)) && state.betha == 0 && state.P == 0 && state.R == 0
    planarsymmetry	= 1;
else
    planarsymmetry  = 0;
end


% In case of symmetry in X,Z-plane, only one half of the collocation points are analyzed to reduce computational effort.
% This requires reducting of arrays beforehand, and restructuring afterwards.
if planarsymmetry
    
    main_in             = [];
    mirr_in             = [];
    shuffle             = [];
    for m = 1:size(geo.main_index,1)
        main_in         = [ main_in     geo.main_index(m,1)  :geo.main_index(m,2) 	];
        mirr_in         = [ mirr_in     geo.mirror_index(m,1):geo.mirror_index(m,2) ];
        shuffle         = [ shuffle     geo.mirror_index(m,1):geo.mirror_index(m,2)         geo.main_index(m,1):geo.main_index(m,2) ];
    end

    lemma2              = ones(1,size(main_in,2));
    
    mCPOINTS(:,:,1)     = CONTROLPOINTS(main_in,1) * lemma * coordcorr(1);
    mCPOINTS(:,:,2)     = CONTROLPOINTS(main_in,2) * lemma * coordcorr(2);
    mCPOINTS(:,:,3)     = CONTROLPOINTS(main_in,3) * lemma * coordcorr(3);

    tcorrM(:,:,1)       = corrM(main_in,:,1);
    tcorrM(:,:,2)       = corrM(main_in,:,2);
    tcorrM(:,:,3)       = corrM(main_in,:,3);
    
    corrM               = tcorrM;

else
    
    lemma2              = ones(1,psize);
    
    LDW                 = zeros(psize,psize,7,3);
    
    mCPOINTS(:,:,1)     = CONTROLPOINTS(:,1) * lemma;
    mCPOINTS(:,:,2)     = CONTROLPOINTS(:,2) * lemma;
    mCPOINTS(:,:,3)     = CONTROLPOINTS(:,3) * lemma;

end

mN(:,:,1)               = lattice.N(:,1) * lemma;
mN(:,:,2)               = lattice.N(:,2) * lemma;
mN(:,:,3)               = lattice.N(:,3) * lemma;




% Calculates induced velocity at the collocation points
% Each iteration calculates the contribution of 1 type of vortex element, afterwards, these are summed.
for j=1:(vsize-1)

    lr1              	= [];
    lr2               	= [];

    tVORTEX(:,1:3,1) 	= lattice.VORTEX(:,j,:);                    
    tVORTEX(:,4:6,1)	= lattice.VORTEX(:,j+1,:); 

    [~,vanalyze,vsame]  = unique(tVORTEX,'rows','first');               % Finds overlapping wake elements

    lr1(:,:,1)      	= ( lattice.VORTEX(vanalyze,j,1)   * lemma2 )' * coordcorr(1);
    lr1(:,:,2)       	= ( lattice.VORTEX(vanalyze,j,2)   * lemma2 )' * coordcorr(2);
    lr1(:,:,3)       	= ( lattice.VORTEX(vanalyze,j,3)   * lemma2 )' * coordcorr(3);
    
    lr2(:,:,1)        	= ( lattice.VORTEX(vanalyze,j+1,1) * lemma2 )' * coordcorr(1);
    lr2(:,:,2)       	= ( lattice.VORTEX(vanalyze,j+1,2) * lemma2 )' * coordcorr(2);
    lr2(:,:,3)       	= ( lattice.VORTEX(vanalyze,j+1,3) * lemma2 )' * coordcorr(3);

    r1                  = lr1 - mCPOINTS(:,vanalyze,:);
    r2                	= lr2 - mCPOINTS(:,vanalyze,:);
    
    r1                	= r1 ./ corrM(:,vanalyze,:);
    r2              	= r2 ./ corrM(:,vanalyze,:);

    tLDW             	= mega(r1,r2,0);

    LDW(:,:,j,:)        = tLDW(:,vsame,:);

end

LDW(isnan(LDW(:,:,:,:))) = 0;

DW                      = -squeeze( sum(LDW,3) );



% Restructure LDW after symmetry assumptions
if planarsymmetry
    
    tDW(main_in,:,1)    =  DW(:,:,1);
    tDW(main_in,:,2)    =  DW(:,:,2);
    tDW(main_in,:,3)    =  DW(:,:,3);
    
    tDW(mirr_in,:,1)    =  DW(:,shuffle,1);
    tDW(mirr_in,:,2)    = -DW(:,shuffle,2);
    tDW(mirr_in,:,3)    =  DW(:,shuffle,3);

    DW                  = tDW;

end

dw                      = sum(DW.*mN,3);



%% Wake relaxation
if wake.relaxed && check && nloop <= wake.loops
    
%     %Preallocation - no preallocation seems quicker
%     wakeindexin             = zeros(wake.number,1);
%     wakeindexout            = zeros(wake.number,1);
%     WAKE                    = zeros(2*psize,3,wake.number);
%     wakeDW                  = zeros(2*psize,psize,3);
%     wakeIW                  = zeros(2*psize,3,wake.number-1);
%     Ys                      = zeros(2*psize,wake.number);
%     Zs                      = zeros(2*psize,wake.number);
    
    for i = 1:lattice.nwake

        % By definition trailing edge is i = 1
        wakeindexin(i)  	= lattice.TEindex1 - (i-1);
        wakeindexin(i+1)	= lattice.TEindex1 - i;
       
        wakeindexout(i)  	= lattice.TEindex2 + (i-1);
        wakeindexout(i+1) 	= lattice.TEindex2 + i;
        
        WAKE(:,1,i)      	= [ lattice.VORTEX(:,wakeindexin(i),1);              lattice.VORTEX(:,wakeindexout(i),1)   ];
        WAKE(:,2,i)       	= [ lattice.VORTEX(:,wakeindexin(i),2);              lattice.VORTEX(:,wakeindexout(i),2)   ];
        WAKE(:,3,i)       	= [ lattice.VORTEX(:,wakeindexin(i),3);              lattice.VORTEX(:,wakeindexout(i),3)   ];
        
        WAKE(:,1,i+1)      	= [ lattice.VORTEX(:,wakeindexin(i+1),1);            lattice.VORTEX(:,wakeindexout(i+1),1) ];
        WAKE(:,2,i+1)    	= [ lattice.VORTEX(:,wakeindexin(i+1),2);            lattice.VORTEX(:,wakeindexout(i+1),2) ];
        WAKE(:,3,i+1)     	= [ lattice.VORTEX(:,wakeindexin(i+1),3);            lattice.VORTEX(:,wakeindexout(i+1),3) ];
        
        % Finds overlapping wake points and symmetries, to reduce the computational effort.
        % This is done only once, as each time step (i) has the same array set-up.
        if i == 1
            [analyze,same,sametrack,mirror,mirrortrack] = sametest(WAKE(:,:,i),planarsymmetry);            
        end
        
        mWAKE(:,:,1)        = WAKE(analyze,1,i) * lemma;
        mWAKE(:,:,2)        = WAKE(analyze,2,i) * lemma;
        mWAKE(:,:,3)        = WAKE(analyze,3,i) * lemma;
        
        wsize               = size(mWAKE,1);
        
        lemma2              = ones(1,wsize);
        
        WDW                 = zeros(length(analyze),size(lattice.VORTEX,1),vsize-1,3);
        
        x                   = WAKE(1,1,i) - WAKE(1,1,1);                    % Distance from trailing edge

        for j=1:(vsize-1)
            
            ls1              	= [];
            ls2               	= [];
            
            tVORTEX(:,1:3,1) 	= lattice.VORTEX(:,j,:);
            tVORTEX(:,4:6,1)	= lattice.VORTEX(:,j+1,:);
            
            [~,vanalyze,vsame]  = unique(tVORTEX,'rows','first');
            
            ls1(:,:,1)      	= ( lattice.VORTEX(vanalyze,j,1)   * lemma2 )';
            ls1(:,:,2)       	= ( lattice.VORTEX(vanalyze,j,2)   * lemma2 )';
            ls1(:,:,3)       	= ( lattice.VORTEX(vanalyze,j,3)   * lemma2 )';
            
            ls2(:,:,1)        	= ( lattice.VORTEX(vanalyze,j+1,1) * lemma2 )';
            ls2(:,:,2)       	= ( lattice.VORTEX(vanalyze,j+1,2) * lemma2 )';
            ls2(:,:,3)       	= ( lattice.VORTEX(vanalyze,j+1,3) * lemma2 )';

            s1                  = ls1 - mWAKE(:,vanalyze,:);
            s2                	= ls2 - mWAKE(:,vanalyze,:);
            
            if j <= lattice.TEindex1-1 || j >= lattice.TEindex2             % Viscous core model only applied on the influence of wake segments
                
            	v               = state.v;                                  % Kinematic viscosity
                
                tWDW            = mega(s1,s2,1,state.AS,x,v);
            else
                tWDW        	= mega(s1,s2,0);
            end

            WDW(:,:,j,:)        = tWDW(:,vsame,:);
            
        end

        % Wake
        WDW(isnan(WDW(:,:,:,:)))    = 0;
        
        twakeDW                     = squeeze( sum(WDW,3) );
        
        % Restructure LDW after symmetry assumptions
        wakeDW(analyze,:,:)         = twakeDW;                              % Analyzed points
        wakeDW(sametrack,:,:)       =  wakeDW(same,:,:);                    % Same points
        wakeDW(mirrortrack,:,:)     =  wakeDW(mirror,:,:);                  % Mirror points
        wakeDW(mirrortrack,:,2)     = -wakeDW(mirror,:,2);
                
        wakeIW(:,1,i)               = wakeDW(:,:,1) * gamma(:,1);
        wakeIW(:,2,i)               = wakeDW(:,:,2) * gamma(:,1);
        wakeIW(:,3,i)               = wakeDW(:,:,3) * gamma(:,1);
    
        dx                          = WAKE(:,1,i+1) - WAKE(:,1,i);
        
        
        % For a steady-state problem, only alpha and beta
        if state.P == 0 && state.Q == 0 && state.R == 0
            
            if i == 1 
                Ys(:,i+1)       	= WAKE(:,2,i) + dx/U_inf .* ( V_inf(2) + wakeIW(:,2,i) );
                Zs(:,i+1)        	= WAKE(:,3,i) + dx/U_inf .* ( V_inf(3) + wakeIW(:,3,i) );
            else
                Ys(:,i+1)           = WAKE(:,2,i) + dx/U_inf .* ( V_inf(2) + 3/2 * wakeIW(:,2,i) - 1/2 * wakeIW(:,2,i-1) );
                Zs(:,i+1)       	= WAKE(:,3,i) + dx/U_inf .* ( V_inf(3) + 3/2 * wakeIW(:,3,i) - 1/2 * wakeIW(:,3,i-1) );
            end
        
            
        % For a dynamic problem, with non-zero P,Q,R
        else
            
            for j = 1:size(WAKE,1)
                Rot(j,:)            = cross(( WAKE(j,:,i) - geo.CG ) , [ -state.P state.Q state.R ]);
            end
            
            t                       = dx ./ ( U_inf + Rot(:,1) );
            
            if i == 1 
                Ys(:,i+1)       	= WAKE(:,2,i) + dx/U_inf .* ( V_inf(2) + Rot(:,2) + wakeIW(:,2,i) );
                Zs(:,i+1)        	= WAKE(:,3,i) + dx/U_inf .* ( V_inf(3) + Rot(:,3) + wakeIW(:,3,i) );
            else
                Ys(:,i+1)           = WAKE(:,2,i) + dx/U_inf .* ( V_inf(2) + Rot(:,2) + 3/2 * wakeIW(:,2,i) - 1/2 * wakeIW(:,2,i-1) );
                Zs(:,i+1)       	= WAKE(:,3,i) + dx/U_inf .* ( V_inf(3) + Rot(:,3) + 3/2 * wakeIW(:,3,i) - 1/2 * wakeIW(:,3,i-1) );
            end
            
        end
            
        r                           = 1;                                    %Underrelaxation factor
        
        dy                          = r * ( Ys(:,i+1) - WAKE(:,2,i+1) );
        dz                          = r * ( Zs(:,i+1) - WAKE(:,3,i+1) );

        
        % Adjusting wake for dy,dz
        
        % incoming wake
        for m = 1:wakeindexin(i+1)
            
            lattice.VORTEX(:,m,2)   = lattice.VORTEX(:,m,2)     + dy(1:psize);      % Y
            lattice.VORTEX(:,m,3)   = lattice.VORTEX(:,m,3)     + dz(1:psize);      % Z
            
        end
        
        % outgoing wake
        for m = wakeindexout(i+1):vsize
            
            lattice.VORTEX(:,m,2)   = lattice.VORTEX(:,m,2)     + dy(psize+1:end);
            lattice.VORTEX(:,m,3)   = lattice.VORTEX(:,m,3)     + dz(psize+1:end);
            
        end

    end
    
end

end





function[DW2] = mega(r1,r2,corr,V_inf,x,v)
%% First part
F1          = cross(r1,r2,3);

LF1         = (sum(F1.^2,3));

F2(:,:,1)   = F1(:,:,1) ./ (LF1);
F2(:,:,2)   = F1(:,:,2) ./ (LF1);
F2(:,:,3)   = F1(:,:,3) ./ (LF1);


%% Next part
Lr1         = sqrt(sum(r1.^2,3));
Lr2         = sqrt(sum(r2.^2,3));

R1(:,:,1)   = r1(:,:,1) ./ Lr1;
R1(:,:,2)   = r1(:,:,2) ./ Lr1;
R1(:,:,3)   = r1(:,:,3) ./ Lr1;

R2(:,:,1)   = r2(:,:,1) ./ Lr2;
R2(:,:,2)   = r2(:,:,2) ./ Lr2;
R2(:,:,3)   = r2(:,:,3) ./ Lr2;

L1          = ( R2 - R1 );


%% Third part
R0          = ( r2 - r1 );

radial_distance = sqrt(( LF1 ./ (sum( R0.^2 , 3 ))));


%% combinging 2 and 3
L2 =  R0(:,:,1) .* L1(:,:,1)...
     +R0(:,:,2) .* L1(:,:,2)...
     +R0(:,:,3) .* L1(:,:,3);
 
%% Downwash
DW(:,:,1)   = F2(:,:,1) .* L2 / (4*pi);
DW(:,:,2)   = F2(:,:,2) .* L2 / (4*pi);
DW(:,:,3)   = F2(:,:,3) .* L2 / (4*pi);

near        = config('near');

DW2(:,:,1)  = DW(:,:,1) .* ( 1 - (radial_distance<near));
DW2(:,:,2)  = DW(:,:,2) .* ( 1 - (radial_distance<near));
DW2(:,:,3)  = DW(:,:,3) .* ( 1 - (radial_distance<near));

if corr
    correction  = ( 1 -  exp( -radial_distance.^2 * V_inf  / ( 4 * v * x )));
    
    DW2(:,:,1)  = DW2(:,:,1) .* correction;
    DW2(:,:,2)  = DW2(:,:,2) .* correction;
    DW2(:,:,3)  = DW2(:,:,3) .* correction;
end


end




% Circulation compressibility correction 
function [corrV] = gamma_compr(state,geo,nofderiv)
    
% Local wing-dependent compressibility correction (empirical)  
if  state.pgcorr == 2
    
    ind            	= geo.wing_index;
    in1           	= 1;
    in2           	= 0;
    
    for n = 1:geo.nwing
        in2              = in2 + ind(n);
        Vcorr( in1:in2 ) = geo.wing_corr(n);
        in1              = in1 + ind(n);
    end
    
    % Setting up correction matrix for number of derivatives
    for j = 1:nofderiv
        corrV(:,j)  = Vcorr';               
    end

% If no compressibility correction is to be applied    
else
    
    corrV           = 1;
    
end

end




% Downwash compressibility correction
function [corrM] = dw_compr(state,geo,psize)

if state.pgcorr == 2
    
    ind                 = geo.wing_index;
    m                   = sum(geo.wing_index);
    in1                 = 1;
    in2                 = 0;

    for n = 1:geo.nwing
        in2             = in2 + ind(n);
        
        if state.pgcorr == 2
            Mcorr( 1:m , in1:in2 )      = geo.wing_corr(n);                 %Empirical wing-dependent correction
        else
            Mcorr( 1:m , in1:in2 )      = 1;                                %No compressibility correction
        
        end
        Mcorr( in1:in2 , in1:in2 )      = 1;
        
        in1             = in1 + ind(n);
    end
    
    corrM(:,:,1)        = Mcorr;  
    corrM(:,:,2)        = Mcorr;
    corrM(:,:,3)        = Mcorr;
    
else
    
    corrM               = ones(psize,psize,3);
    
end

end



% Tests for overlapping and symmetrical points
function [analyze,same,sametrack,mirror,mirrortrack] = sametest(POINTS,symmetry)

ptsize      = size(POINTS,1);
tracker   	= zeros(ptsize,1);
tracker(1) 	= 1;

for k = 2:ptsize
    
    l       = 1;
    found   = 0;
    
    while ~found && l < k
        
        % Equality test
        if isequal(POINTS(k,:),POINTS(l,:))
            
            tracker(k)  = l;
            found       = 1;
            
    	% Mirror test
        elseif symmetry && isequal(POINTS(k,1),POINTS(l,1)) && isequal(POINTS(k,2),-POINTS(l,2)) && isequal(POINTS(k,3),POINTS(l,3))
            
            tracker(k)  = -l;
            found       = 1;
            
        else
            tracker(k)  = k;
        end
        
        l = l + 1;
    end
end

% Elements to be analyzed
analyze                 = unique(tracker);
analyze                 = analyze(analyze>0);

% Non-analyzed elements that are equal to others
sametrack               = [1:ptsize]';
same                    = tracker;

sametrack(analyze)      = 0;
same(analyze)           = 0;

sametrack(same<0)       = 0;
same(same<0)            = 0;

sametrack               = sametrack(same~=0);
same                    = same(same~=0);


% Non-analyzed elements that are mirrors of others (remaining elements)
mirrortrack             = [1:ptsize]';
mirror                  = tracker;

mirrortrack(analyze)  	= 0;
mirror(analyze)      	= 0;

mirrortrack(sametrack) 	= 0;
mirror(sametrack)      	= 0;

mirrortrack           	= mirrortrack(mirror~=0);
mirror                  = -mirror(mirror~=0);

end


