function [results]=solverloop5(results,quest,JID,lattice,state,geo,ref,solver)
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
% usage: []=solverloop(results,quest,JID,lattice,state,geo,ref);
%
% This is the main computational function of Tornado. It computes allf of
% the results in the RESULTS struct. QUEST is a switch for which type of
% computation is to be performed. JID is the Job IDentifier, which is used
% to name the resultfiles. LATTICE, STATE, GEO and REF are all input
% structures defined in inpt and statesetup.
%
% Example:
%
%   []=solverloop(results,quest,JID,lattice,state,geo,ref);
%
% Calls:
%           solver8
%           coeff_create
%           spanload6
%           terror
%           solver_svl
%           solver_sym
%           fLattice_setup
%           
%
% Author: Tomas Melin <melin@kth.se>
% Keywords: Tornado core function
%
% Revision History:
%   Bristol,  2007 06 27:  Addition of new header. TM.
%   Bristol,  2007 06 25:  Subsidary functions moved inline, TM
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
settings=config('startup');
resetstate=state;


%%%%%%%%%%%%%%%%%%
%determine flap settings on flapped partitions

rudder_index=find(geo.flapped);
flap_setting=geo.flap_vector(rudder_index);


% tdisp(' ')
% tdisp('Tornado run.') 
% tdisp(' ')
switch(quest)
   
case 1  
  [results]=solver9(results,state,geo,lattice,ref);
  [results]=coeff_create2(results,lattice,state,ref,geo);   

%   fname=strcat(JID,'-Cx');
%   cd(settings.odir)
%   		save(fname,'results','geo','lattice','state','ref')
%   cd(settings.hdir)
%   
%   tdisp(' ')
%   tdisp(strcat(' Solution available in output/',fname))
%   tdisp(' ')
    
  
case 2
   lock(4)=0;
   
   a1=input('	From alfa [deg]: ')*pi/180;
   b1=input('	Increment [deg]: ')*pi/180;
   c1=input('	To alpha [deg]: ')*pi/180;
   j=0;

   results.matrix=ones(9,6,1);
   for alpha=a1:b1:c1
        
        state.alpha=alpha;
        j=j+1;
        
        [lattice,ref]=fLattice_setup2(geo,state,0);  
        [results]=solver9(results,state,geo,lattice,ref);
        [results]=coeff_create2(results,lattice,state,ref,geo);

 
      	results.alpha_sweep(j)=state.alpha;	
        
        
results.matrix(:,:,j)=[results.CL results.CL_a results.CL_b results.CL_P results.CL_Q results.CL_R
           results.CD results.CD_a results.CD_b results.CD_P results.CD_Q results.CD_R
           results.CC results.CC_a results.CC_b results.CC_P results.CC_Q results.CC_R
           results.Cl results.Cl_a results.Cl_b results.Cl_P results.Cl_Q results.Cl_R
           results.Cm results.Cm_a results.Cm_b results.Cm_P results.Cm_Q results.Cm_R
           results.Cn results.Cn_a results.Cn_b results.Cn_P results.Cn_Q results.Cn_R
           results.CX results.CX_a results.CX_b results.CX_P results.CX_Q results.CX_R
           results.CY results.CY_a results.CY_b results.CY_P results.CY_Q results.CY_R
           results.CZ results.CZ_a results.CZ_b results.CZ_P results.CZ_Q results.CZ_R]; 
        
        

end
   state=resetstate;
   fname=strcat(JID,'-Cx_alpha');
%    cd(settings.odir)
%    	save(fname,'results','geo','state','lattice','ref')
%    cd(settings.hdir)
   
   disp(' ')
   disp(strcat(' Solution available in output/',fname))
   disp(' ')
   
   
   
   
   

case 3
   lock(5)=0;
   a=input('	From beta [deg]: ')*pi/180;
   b=input('	Increment [deg]: ')*pi/180;
   c=input('	To beta [deg]: ')*pi/180;
   i=0;
   results.matrix=ones(9,6,1);
   for angle=a:b:c
        i=i+1;
        state.betha=angle;
        
        [lattice,ref]=fLattice_setup2(geo,state,0); 
        [results]=solver9(results,state,geo,lattice,ref);
        [results]=coeff_create2(results,lattice,state,ref,geo);

      	results.betha_sweep(i)=angle;
      
        results.matrix(:,:,i)=[results.CL results.CL_a results.CL_b results.CL_P results.CL_Q results.CL_R
           results.CD results.CD_a results.CD_b results.CD_P results.CD_Q results.CD_R
           results.CC results.CC_a results.CC_b results.CC_P results.CC_Q results.CC_R
           results.Cl results.Cl_a results.Cl_b results.Cl_P results.Cl_Q results.Cl_R
           results.Cm results.Cm_a results.Cm_b results.Cm_P results.Cm_Q results.Cm_R
           results.Cn results.Cn_a results.Cn_b results.Cn_P results.Cn_Q results.Cn_R
           results.CX results.CX_a results.CX_b results.CX_P results.CX_Q results.CX_R
           results.CY results.CY_a results.CY_b results.CY_P results.CY_Q results.CY_R
           results.CZ results.CZ_a results.CZ_b results.CZ_P results.CZ_Q results.CZ_R];

	end
       state=resetstate;

	fname=strcat(JID,'-Cx_beta');

%    cd(settings.odir)
%       save(fname,'results','geo','state','lattice','ref')
%    cd(settings.hdir)
      
   disp(' ')
   disp(strcat(' Solution available in output/',fname))
   disp(' ')
   
   
   
   
case 5
   lock(7)=0;
   a=input('	From P [deg/s]: ')*pi/180;
   b=input('	Increment [deg/s]: ')*pi/180;
   c=input('	To P [deg/s]: ')*pi/180;
   i=0;
   results.matrix=ones(9,6,1);
   for angle=a:b:c
        i=i+1;
        state.P=angle;
        
        [lattice,ref]=fLattice_setup2(geo,state,0); 
        [results]=solver9(results,state,geo,lattice,ref);
        [results]=coeff_create2(results,lattice,state,ref,geo);

      	results.P_sweep(i)=angle;
       
                results.matrix(:,:,i)=[results.CL results.CL_a results.CL_b results.CL_P results.CL_Q results.CL_R
           results.CD results.CD_a results.CD_b results.CD_P results.CD_Q results.CD_R
           results.CC results.CC_a results.CC_b results.CC_P results.CC_Q results.CC_R
           results.Cl results.Cl_a results.Cl_b results.Cl_P results.Cl_Q results.Cl_R
           results.Cm results.Cm_a results.Cm_b results.Cm_P results.Cm_Q results.Cm_R
           results.Cn results.Cn_a results.Cn_b results.Cn_P results.Cn_Q results.Cn_R
           results.CX results.CX_a results.CX_b results.CX_P results.CX_Q results.CX_R
           results.CY results.CY_a results.CY_b results.CY_P results.CY_Q results.CY_R
           results.CZ results.CZ_a results.CZ_b results.CZ_P results.CZ_Q results.CZ_R];

         
   end
      state=resetstate;

   fname=strcat(JID,'-Cx_P');
 
%    cd(settings.odir)
%      save(fname,'results','geo','state','lattice','ref')
%    cd(settings.hdir)
   
   disp(' ')
   disp(strcat(' Solution available in output/',fname))
   disp(' ')
   
case 6
   lock(8)=0;
   a=input('	From Q [deg/s]: ')*pi/180;
   b=input('	Increment [deg/s]: ')*pi/180;
   c=input('	To Q [deg/s]: ')*pi/180;
   i=0;
   results.matrix=ones(9,6,1);
   for angle=a:b:c
      i=i+1;
         
        state.Q=angle;
        
        [lattice,ref]=fLattice_setup2(geo,state,0); 
        [results]=solver9(results,state,geo,lattice,ref);
        [results]=coeff_create2(results,lattice,state,ref,geo);

      	results.Q_sweep(i)=angle;
      
        results.matrix(:,:,i)=[results.CL results.CL_a results.CL_b results.CL_P results.CL_Q results.CL_R
           results.CD results.CD_a results.CD_b results.CD_P results.CD_Q results.CD_R
           results.CC results.CC_a results.CC_b results.CC_P results.CC_Q results.CC_R
           results.Cl results.Cl_a results.Cl_b results.Cl_P results.Cl_Q results.Cl_R
           results.Cm results.Cm_a results.Cm_b results.Cm_P results.Cm_Q results.Cm_R
           results.Cn results.Cn_a results.Cn_b results.Cn_P results.Cn_Q results.Cn_R
           results.CX results.CX_a results.CX_b results.CX_P results.CX_Q results.CX_R
           results.CY results.CY_a results.CY_b results.CY_P results.CY_Q results.CY_R
           results.CZ results.CZ_a results.CZ_b results.CZ_P results.CZ_Q results.CZ_R];
         
    
      end
         state=resetstate;

      fname=strcat(JID,'-Cx_Q');

%    cd(settings.odir)
%       save(fname,'results','geo','state','lattice','ref')
%    cd(settings.hdir)
      
   disp(' ')
   disp(strcat(' Solution available in output/',fname))
   disp(' ')
   
case 7
   lock(9)=0;
   a=input('	From R [deg/s]: ')*pi/180;
   b=input('	Increment [deg/s]: ')*pi/180;
   c=input('	To R [deg/s]: ')*pi/180;
   i=0;
   results.matrix=ones(9,6,1);
   for angle=a:b:c
      i=i+1;
         
        state.R=angle;
        
        [lattice,ref]=fLattice_setup2(geo,state,0); 
        [results]=solver9(results,state,geo,lattice,ref);
        [results]=coeff_create2(results,lattice,state,ref,geo);

      	results.R_sweep(i)=angle;
      
        results.matrix(:,:,i)=[results.CL results.CL_a results.CL_b results.CL_P results.CL_Q results.CL_R
           results.CD results.CD_a results.CD_b results.CD_P results.CD_Q results.CD_R
           results.CC results.CC_a results.CC_b results.CC_P results.CC_Q results.CC_R
           results.Cl results.Cl_a results.Cl_b results.Cl_P results.Cl_Q results.Cl_R
           results.Cm results.Cm_a results.Cm_b results.Cm_P results.Cm_Q results.Cm_R
           results.Cn results.Cn_a results.Cn_b results.Cn_P results.Cn_Q results.Cn_R
           results.CX results.CX_a results.CX_b results.CX_P results.CX_Q results.CX_R
           results.CY results.CY_a results.CY_b results.CY_P results.CY_Q results.CY_R
           results.CZ results.CZ_a results.CZ_b results.CZ_P results.CZ_Q results.CZ_R];

	end
       state=resetstate;

	fname=strcat(JID,'-Cx_R');
   cd(settings.odir)
        save(fname,'results','geo','state','lattice','ref')
   cd(settings.hdir)
   
   disp(' ')
   disp(strcat(' Solution available in output/',fname))
   disp(' ')
   
case 4
   lock(6)=0;
  
   
    if sum(sum(geo.flapped))>0
              rudder=input('Sweep rudder number: [1..]: ');         
              [n,m]=find(geo.flapped');
    else
             disp(' No trailing edge control surfaces in the current geometry.')
             return
    end
    
    resetdelta=geo.flap_vector;
    a=input('	From delta [deg]: ')*pi/180;
    b=input('	Increment [deg]: ')*pi/180;
    c=input('	To  delta [deg]: ')*pi/180;
    i=0;
    def=a;
    results.matrix=ones(9,6,1);

   for angle=a:b:c
      i=i+1;

      geo.flap_vector(m(rudder),n(rudder))=angle;
        
      [lattice,ref]=fLattice_setup2(geo,state,0); 
      [results]=solver9(results,state,geo,lattice,ref);
      [results]=coeff_create2(results,lattice,state,ref,geo);

      results.delta_sweep(i)=angle;
      
        results.matrix(:,:,i)=[results.CL results.CL_a results.CL_b results.CL_P results.CL_Q results.CL_R
           results.CD results.CD_a results.CD_b results.CD_P results.CD_Q results.CD_R
           results.CC results.CC_a results.CC_b results.CC_P results.CC_Q results.CC_R
           results.Cl results.Cl_a results.Cl_b results.Cl_P results.Cl_Q results.Cl_R
           results.Cm results.Cm_a results.Cm_b results.Cm_P results.Cm_Q results.Cm_R
           results.Cn results.Cn_a results.Cn_b results.Cn_P results.Cn_Q results.Cn_R
           results.CX results.CX_a results.CX_b results.CX_P results.CX_Q results.CX_R
           results.CY results.CY_a results.CY_b results.CY_P results.CY_Q results.CY_R
           results.CZ results.CZ_a results.CZ_b results.CZ_P results.CZ_Q results.CZ_R];
      

	end
    
    geo.flap_vector=resetdelta;

	fname=strcat(JID,'-Cx_d');

   cd(settings.odir)
        save(fname,'results','geo','state','lattice','ref')
   cd(settings.hdir)  
   
   disp(' ')
   disp(strcat(' Solution available in output/',fname))
   disp(' ')
   
   %Resetting control surfaces to zero deflection
   geo.flap_vector(n(rudder),m(rudder))=0;
   [lattice,ref]=fLattice_setup2(geo,state,0);  
   
   %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
  
case 8
   disp(' Option removed')
    
case 10
    %Estimated Zero Lift Drag, Eckerts equation.
    tdisp('Friction drag estimation.')
    [rho a p mu]=ISAtmosphere(state.ALT);     %Calling International Standard atmosphere.
    Mach=state.AS/a;                           %Computing local TAS 
    
    [results.CD0 results.Re results.Swet results.Vol]=zeroliftdragpred(Mach,state.ALT,geo,ref);

    fname=strcat(JID,'-Cnull');

    cd(settings.odir)
            save(fname,'results','geo','state','lattice','ref')
    cd(settings.hdir)  
    
    
    case 11  
    disp(' Option removed')
case 12
    disp(' Option removed')
  
    
case 13
   disp('****************** ')
   disp(' Trim aircraft around:')
   disp('   [1]  Roll axis.')
   disp('   [2]  Pitch axis.')
   disp('   [3]  Yaw axis.')
   trimaxis=input('   Axis [1 2 3]:  ');
   disp(' ') 
   disp(' Trim aircraft by:')
   disp('   [1]  Changing wing incidence.')
   disp('   [2]  Changing control effector setting.')
   choice=input('   Please enter option frome above please: ');
   disp(' ') 
   if choice==1;
        trimwing=input('   Which number is the wing to trim with: ');
        trimrudder=0;
        
   elseif choice==2
        trimrudder=input('   Which number is the control effector to trim with: ');
        trimwing=0;
   else
       disp('Bad input.')
       return
   end
   
   disp(' ') 
   solvertype=1;
   [results,rudderangle]=ztrim2(geo,state,trimaxis,trimwing,trimrudder,solvertype);
    disp(' ') 
   
   if choice==1;
      disp(('Aircraft will be in trim with an additional'));
      disp(strcat(('wing incidence setting of degrees: '),num2str(rudderangle*180/pi)));    
   end
    
   if choice==2;
      disp(strcat(('Aircraft will be in trim with a control effector setting of degrees: '),num2str(rudderangle*pi/180)));
   
   end
   disp(' ');
    
   
   
  fname=strcat(JID,'-Cx');
  cd(settings.odir)
  		save(fname,'results','geo','lattice','state','ref')
  cd(settings.hdir)
  
  tdisp(' ')
  tdisp(strcat(' Trimmed solution available in output/',fname))
  tdisp(' ')
   
    
    return
   lock(4)=0;
   
   a1=input('	From alfa [deg]: ')*pi/180;
   b1=input('	Increment [deg]: ')*pi/180;
   c1=input('	To alpha [deg]: ')*pi/180;
   j=0;

   results.matrix=ones(9,6,1);
   for alpha=a1:b1:c1
        
        state.alpha=alpha;
        j=j+1;
        
        twistdelta=0.001;
        twistdistr=geo.TW(trimwing,:,:);
        converged=0;
        [lattice,ref]=fLattice_setup2(geo,state,1);  
        [results]=solver9(results,state,geo,lattice,ref);
        [results]=coeff_create2(results,lattice,state,ref,geo);
        Cm0=results.Cm;
        k=0;
        while converged==0;
        k=k+1
            %figure(1);plot(k,Cm0,'*');hold on;ylabel('Cm')
            
            geo.TW(trimwing,:,:)=geo.TW(trimwing,:,:)+twistdelta;
            %figure(2);plot(k,(geo.TW(trimwing,1,1))*180/pi,'*');hold on;ylabel('Twist')
            %figure(3);plot((geo.TW(trimwing,1,1))*180/pi,Cm0,'o');hold on;xlabel('Twist');ylabel('Cm')
            
            [lattice,ref]=fLattice_setup2(geo,state,1);  
            [results]=solver9(results,state,geo,lattice,ref);
            [results]=coeff_create2(results,lattice,state,ref,geo);
            
            Cm1=results.Cm;
            
            dCm_dTW=(Cm1-Cm0)/twistdelta;
            Cm0=Cm1;
            
            twistdelta=-Cm0/dCm_dTW;
            
            if abs(results.Cm)<0.001
                converged=1;
                disp('C O N V E R G E D ! ! !')
            end
        end
       
        results.twistdistr(j,:)=(geo.TW(trimwing,1,1)); 
 
      	results.alpha_sweep(j)=state.alpha;	
        
        
results.matrix(:,:,j)=[results.CL results.CL_a results.CL_b results.CL_P results.CL_Q results.CL_R
           results.CD results.CD_a results.CD_b results.CD_P results.CD_Q results.CD_R
           results.CC results.CC_a results.CC_b results.CC_P results.CC_Q results.CC_R
           results.Cl results.Cl_a results.Cl_b results.Cl_P results.Cl_Q results.Cl_R
           results.Cm results.Cm_a results.Cm_b results.Cm_P results.Cm_Q results.Cm_R
           results.Cn results.Cn_a results.Cn_b results.Cn_P results.Cn_Q results.Cn_R
           results.CX results.CX_a results.CX_b results.CX_P results.CX_Q results.CX_R
           results.CY results.CY_a results.CY_b results.CY_P results.CY_Q results.CY_R
           results.CZ results.CZ_a results.CZ_b results.CZ_P results.CZ_Q results.CZ_R]; 
        
        

  fname=strcat(JID,'-Cx');
  cd(settings.odir)
  		save(fname,'results','geo','lattice','state','ref')
  cd(settings.hdir)
  
  tdisp(' ')
  tdisp(strcat(' Trimmed solution available in output/',fname))
  tdisp(' ')     
    
    
    
   end

   
   
   
   state=resetstate;
   fname=strcat(JID,'-Cx_alpha');
   cd(settings.odir)
   	save(fname,'results','geo','state','lattice','ref')
   cd(settings.hdir)
   
   disp(' ')
   disp(strcat(' Solution available in output/',fname))
   disp(' ')
   
   
   
   case 14 
    disp(' ')
    disp('**********')
    disp(' ')
    wing=input('Check grid convergence on wing number: ');
    disp(' ')
    disp('Check convergence in direction: ')
    disp(' [1].   Chord wise.')
    disp(' [2].   Span wise.')
    disp(' ')
    direction=input('Direction [1 2]: ');
    disp(' ')
    criterion=input('Convergence criterion (recommend 0.01): ');
    
    converge=zgridconverge2(geo,state,wing,direction,criterion);
    
    if converge.converged
        update=input('Do you wish to update current geometry, [0 1]:');
        if update
            geo.nx=converge.nx;
            geo.ny=converge.ny;
            lattice=[];
        end
    end
   
    case 15
    disp(' ')
    disp('**********')
    disp(' ')
    CLmax=input('Main wing profile maximum CL: ');
    
    [results state]=zfindstall(geo,state,ref,results,CLmax);
    disp(' ')
    disp(strcat('Stall angle of attack [deg]: ',num2str(state.alpha*180/pi)));
    disp(' ')   
    
   
    fname=strcat(JID,'-Cx');
    cd(settings.odir)
       	save(fname,'results','geo','lattice','state','ref')
    cd(settings.hdir)
  
    tdisp(' ')
    tdisp(strcat(' Solution available in output/',fname))
    tdisp(' ')
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
case 0
  
otherwise
   terror(9)
end
   lock(3)=0;
end %function
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


