%% Function to check whether a laminate meets certain design rules
% In this function a laminate is checked for certain design rules like the
% '10% rule', +/-45's at the outside, maximum ply stack thickness, etc.

% input
% layupshort: short notation of laminate suitable for Stringers.getLayup function
% midply: angle of the midply (either 0, 90 or NaN) which is suitable
%         for the Stringers.getLayup function
% tply: thickness of the ply
% loadcase: load case of the laminate (either 'tension' or 'compression')
% stringertype: stringer type under consideration (either 'T' or 'C')
% member: number of the member under consideration (from bottom to top)
% perc10Rule: exact percentage used for the '10% rule'
% maxtplystacks: maximum thickness of same ply stack
% Bcrip: boolean on crippling considerations
% B45outside: boolean on whether +/-45's are required at the outside of the
%             laminate
% Bfast: boolean on whether 40% +/- 45's are required from fastener
%        considerations

% output
% Bcheck: boolean which states whether the laminate meets all requirements
%         Bcheck == 1 -> laminate is ok
%         Bcheck == 0 -> laminate is not ok

function [Bcheck] = checkLaminate(layupshort,midply,tply,loadcase,...
                                  stringertype,member,perc10Rule,...
                                  maxtplystacks,Bcrip,B45outside,Bfast)

% Set Bcheck to 1 and get complete lay-up
Bcheck = 1;
layup = Stringers.getLayup(layupshort,midply,'b','s');

%-% ------------------------------------------------------------------- %-%                          
%-%                            10% Rule                                 %-%
%-% ------------------------------------------------------------------- %-%
% Check the laminate for the 10% rule (or another percentage given in by
% the user)
noZeros = sum(layup == 0);
noNints = sum(layup == 90);
noForfs = sum(layup == 45);
noPlies = length(layup);

% Check zeros
if (noZeros/noPlies)*100<perc10Rule && perc10Rule > 0
    Bcheck = 0;
% Check nineties
elseif (noNints/noPlies)*100<perc10Rule && perc10Rule > 0
    Bcheck = 0;
% Check fortyfives
elseif (noForfs/noPlies)*100<perc10Rule && perc10Rule > 0
    Bcheck = 0;
end
    
%-% ------------------------------------------------------------------- %-%                          
%-%                       Ply stack thickness                           %-%
%-% ------------------------------------------------------------------- %-%
% Determine the maximum number of plies from the given maximum ply stack
% thickness
maxNoPliesStack = floor(maxtplystacks/tply);

% Determine ply stacks of zeros and nineties
q0 = diff([1 layup 1] == 0);
noZerosPlyStack = find(q0 == -1) - find(q0 == 1);

q90 = diff([1 layup 1] == 90);
noNintsPlyStack = find(q90 == -1) - find(q90 == 1);

% Check zeros
if max(noZerosPlyStack) > maxNoPliesStack
    Bcheck = 0;
% Check nineties
elseif max(noNintsPlyStack) > maxNoPliesStack    
    Bcheck = 0;
end

%-% ------------------------------------------------------------------- %-%                          
%-%                     Crippling considerations                        %-%
%-% ------------------------------------------------------------------- %-%
% If crippling considerations are valid then check (25% zeros and 25% 45's)
if (noZeros/noPlies)*100<25 && Bcrip == 1
    Bcheck = 0;  
elseif (noForfs/noPlies)*100<12.5 && Bcrip == 1
    Bcheck = 0;   
end

%-% ------------------------------------------------------------------- %-%                          
%-%                        45's on the outside                          %-%
%-% ------------------------------------------------------------------- %-%
% Check whether 45's are present and whether this is required
if ~((layup(1)==45 && layup(2)==-45) || (layup(1)==-45 && layup(2)==45))...
                                                         && B45outside == 1
    Bcheck = 0;  
end

%-% ------------------------------------------------------------------- %-%                          
%-%                     Fastener considerations                         %-%
%-% ------------------------------------------------------------------- %-%
% If fastener considerations are valid then check (40% +/- 45's) 
if (noForfs/noPlies)*100<20 && Bfast == 1 && member == 1
    Bcheck = 0;   
end