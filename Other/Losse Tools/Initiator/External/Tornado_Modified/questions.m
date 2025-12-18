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
% usage: [output] = questions (A)
%
% This function displays the user interface texts and collects
% input data, which is a selection from a list of tasks. A is the number
% of the menu to be displayed.
%
% Example:
%
%  answ=questions(1);       %question string generator function
%   switch (answ)
%       case 1
%           %enter new geometry variables 
%           [geo]=inpt18(geo);    
%           stat=0;
%       case 2
%           %Enter new state variables   
%           [state]=statesetup2(state);
%           stat=0;   
%       Otherwise
%           return
%       end
%
% Calls:
%           none
%
% Author:   Tomas Melin <melin@kth.se>
% Keywords: Tornado text based user interface
%
% Revision History:
%   Bristol, 2007-06-27:  Addition of new header. TM
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [output]=questions(no)


switch no
case 1
  	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
	disp('"  TORNADO  Version 134      (build 20071218)         ')
	disp('"  Main Menu                                          ')
	disp('"                                                     ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
    disp(' ')
   disp(' Input operations. ');
   disp(' ')
   disp('	[1]. Aircraft geometry setup')
   disp('	[2]. Flight condition setup')
   disp('	[3]. Change rudder setting')
   disp('	[4]. Move reference point ')
   disp(' ')
   disp(' Lattice operations. ');
   disp(' ')
   disp('	[5]. Generate lattice. ')
   disp('	     ')
   disp(' Computation operations.')
   disp(' ')
   disp(' 	[6]. Processor access')
   disp(' ')
   disp(' Post processing and interactive operations.')
   disp(' ')
   disp('	[7]. Post processing, Result/Plot functions')
   disp('	[8]. Keyboard access')
   disp(' ')
   disp(' Auxiliary operations.')
   disp(' ')
   disp('	[9]. About / Release Info')
   disp('	[0]. Exit Tornado')
	disp(' ')
	output=input('	Please enter choice from above: ');
case 2
   disp(' ')
   disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
	disp('"  Main Menu                                         ')
   disp('"      |---->Geometry setup menu                     ')
   disp('"                                                    ')
   disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')

   disp(' ')
   disp('	[1]. Define new geometry ')   
   disp('	[2]. Load geometry')
   disp('	[3]. Edit current geometry')
   disp('	[4]. Save current geometry')
   disp(' ')
   disp('	[0]. Back / up menu')
   disp(' ')
   output=input(' 	Please enter choice from above: ');
case 3
   %Orphaned case
   disp(' ')
   disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
	disp(' ')
	disp(' ')
   disp('	[1]. Save data to disk.')   
   disp('	[2]. Continue / up menu. ')
   disp(' ')
	output=input('	Please enter choice from above: ');
case 4
   disp(' ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
   disp('"                                                    ')
   disp('"  Main Menu                                         ')
   disp('"      |---->State setup menu                        ')
   disp('"                                                    ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
	disp(' ')
	disp('	[1]. Define new state ')   
   disp('	[2]. Load state')
   disp('	[3]. Save current state')
	disp(' ')
	disp('	[0]. Back / up menu')
	disp(' ')
	output=input(' Please enter choice from above: ');

case 5
   disp(' ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
   disp('"                                                    ')
   disp('"  Main Menu                                         ')
   disp('"      |----->Move reference point                   ')
   disp('"                                                    ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
	disp(' ')
	disp('	[1]. Move reference point in x')   
	disp('	[2]. Move reference point in y')
	disp('	[3]. Move reference point in z')
   disp(' ')
   disp('	[4]. Move reference point to position on MAC')

   disp(' ')
	disp('	[0]. Cancel')
	disp(' ')
	output=input(' Please enter choice from above: ');
case 6
   disp(' ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
   disp('"                                                    ')
   disp('"  Main Menu                                         ')
   disp('"      |---->Geometry setup menu                     ')
   disp('"                    |---------->Geometry editor menu')
   disp('"                                                    ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')  
   disp(' ')
   disp('[1] Add Wing')
   disp('[2] Remove Wing')
   disp(' ')
   disp('[3] Add partition to a wing')
   disp('[4] Remove partition from a wing')
   disp(' ')
   disp('[5] View wing data')
   disp(' ')
	disp('[6] Edit wing/partition data')   
   disp(' ')
   disp('[7] Plot Geometry')
   disp(' ')
   disp('[0] Back / up menu')
   disp(' ')
   output=input(' Please enter choice from above: ');
case 7
   disp(' ')
   disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
   disp('"                                                    ')
   disp('" Main Menu                                          ')
   disp('"     |---->Main processor menu                      ')
   disp('"                                                    ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')

   disp('[1]. Simple solution computation. Forces/Coefficients only') 
   disp(' ')
   disp('[2]. Alpha sweep computation ')
   disp('[3]. Beta sweep computation ')
   disp('[4]. Delta sweep computation ')
   disp(' ')
   disp('[5]. Roll rate sweep computation ')
   disp('[6]. Pitch rate sweep computation ')
   disp('[7]. Yaw rate sweep computation ')
   disp(' ')
   disp(' ')
   disp('Higher level methods')
   disp('[10]. Zero lift drag prediction ') 
   disp('[13]. Auto-trimmed simple solution. ') 
   disp('[14]. Grid convergence study.')
   disp('[15]. Find stall angle of attack.')
   disp(' ')
   disp('[0]. Cancel ')
   disp(' ')
   
case(8)
   disp(' ')
   disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
   disp('"                                                    ')
   disp('"  Main Menu                                         ')
   disp('"      |---->Tornado post processing functions       ')
   disp('"                                                    ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')

	disp(' ')
	disp(' [1].  Clear plots')
	disp(' ')
	disp(' [2].  Geometry plot')
	disp(' [3].  Solution plot, simple state')   
	disp(' ')
	disp(' [5].  Solution plot, Alpha sweep ')
	disp(' [6].  Solution plot, Beta sweep')
	disp(' [7].  Solution plot, Delta sweep')
	disp(' [8].  Solution plot, Roll rate sweep')
	disp(' [9].  Solution plot, Pitch rate sweep')
	disp(' [10]. Solution plot, Yaw rate sweep')
	disp(' ')
    disp(' [11]. Perform a trefftz plane analysis, (experimental).') 
   
    disp(' [12]. Plot zero lift drag estimation')
   
    disp(' [13]. Plot derivative definitions,')
    disp(' ')
    disp(' [14]. Export simple state results to textfile.')
    disp(' ')
	disp(' [0].  Back / up menu')
   disp(' ')
   
case(9)
   disp(' ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
	disp('"                                                    ')
   disp('"  Release info / Copyright info                     ')
   disp('"                                                    ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
   disp(' ')
   disp(' [1]. Release info ')
	disp(' [2]. Copyright info ')
	disp(' ')
	disp(' [0]. Back / up menu')
   disp(' ')
   
case(10)
   disp(' ')
	disp('""""""""""""""""""""""""""""""""""""""""""""""""""""""')
   disp(' ')
   output=input(' Enter JID to plot: ','s');
   disp(' ')
 
    
    
 case(11)    
             disp(' ')
             disp('******************')        
             disp('Enter which type of speed you whish to enter: ')
             disp(' ')
             disp(' International units:')
             disp(' ')
             disp(' [1]. True airspeed (TAS) at SSL             [m/s]')
             disp(' [2]. True airspeed (TAS) at altitude        [m/s, m]')
             disp(' [3]. Equivalent airspeed (EAS) at altitude  [m, m/s]')
             disp(' [4]. Calibrated air speed (CAS) at altitude [m, m/s] ')
             disp(' [5]. Mach number at altitude                [-, m] ')
             disp(' ')
             disp(' Imperial Units:')
             disp(' ')
             disp(' [6]. True airspeed (TAS) at altitude        [kts, ft]')
             disp(' [7]. Equivalent airspeed (EAS) at altitude  [kts, ft]')
             disp(' [8]. Calibrated air speed (CAS) at altitude [kts, ft] ')
             disp(' [9]. Mach number at altitude                [-, ft] ')
             disp(' ')
             disp(' ')
             disp('         If unsure, select option number one.')
             disp(' ')
             output=input('       Type of speed selection: '); 
    
    
    case(12)
        disp('******************')        
        disp('Which type of method to use: ')
        disp(' ')
        disp('      [0] = Freestream following wake, Tornado method')
        disp('      [1] = Fixed wake, standard VLM method')
        disp('  ')
        output=input('       Type of lattice selection: ');
    

    
    
    otherwise
    
        
        
        
        
end
