%% Function to extend a laminate according to the design rules
% In this function an initial laminate is changed by adding a midply
% to further improve it. This is done so that the improved laminate can be
% used for optimization.

% input
% layupshort: short notation of laminate suitable for Stringers.getLayup function
% midply: angle of the midply (either 0, 90 or NaN) which is suitable
%         for the Stringers.getLayup function
% tply: thickness of the ply
% perc10Rule: exact percentage used for the '10% rule'
% maxtplystacks: maximum thickness of same ply stack
% Bcrip: boolean on crippling considerations
% B45outside: boolean on whether +/-45's are required at the outside of the
%             laminate
% Bfast: boolean on fastening considerations

% output
% newlayupshort: short notation of laminate suitable for Stringers.getLayup function
% newmidply: angle of the midply (either 0, 90 or NaN) which is suitable
%            for the Stringers.getLayup function
% newlayup: the complete new lay-up that has been found

function [newlayupshort newmidply newlayup] = ...
          addPly_midply(layupshort,midply,tply,perc10Rule,maxtplystacks,...
                                                    Bcrip,B45outside,Bfast)

% Get a vector with the full lay-up of the laminate
layup = Stringers.getLayup(layupshort,midply,'b','s');

%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%
% Check initial laminate
%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%

% Check the laminate that has been given in for design rules
Bcheck = Plates.checkLaminate_plate(layupshort,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);

% Stop program if the initial laminate does not comply
if Bcheck == 0
    disp(' ')
    disp('Execution stopped because initial laminate does not meet')
    disp('requirements.')
    keyboard
end

%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%
% Add a ply to the laminate
%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%
% In this section several attempts are made to add a ply to the laminate.
Bcheck = 0;

%-% STEP I %-%
% Add a ninety ply as midply, or else a zero ply as midply
if isnan(midply)
    % Try the ninety midply
    midplytry = 90;
    
    Bcheck = Plates.checkLaminate_plate(layupshort,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % if the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshort,midplytry,'b','s');
        newlayupshort = layupshort;
        newmidply = midplytry;
        return
    end
    
    % Try the zero midply
    midplytry = 0;
    
    Bcheck = Plates.checkLaminate_plate(layupshort,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % if the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshort,midplytry,'b','s');
        newlayupshort = layupshort;
        newmidply = midplytry;
        return
    end
end

% If no midply could be added then simply return empty matrices as
% solutions
newlayup = [];
newlayupshort = [];
newmidply = [];

return