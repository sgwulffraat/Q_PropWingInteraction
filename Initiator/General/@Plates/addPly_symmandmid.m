%% Function to extend a laminate according to the design rules
% In this function an initial laminate is changed by adding a 0 or 90 ply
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
      addPly_symmandmid(layupshort,midply,tply,perc10Rule,maxtplystacks,...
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
% Add a ninety ply from inside to outside and a 90 degree midply
i = 1;
while Bcheck == 0 && i <= length(layupshort)
    midplytry = 90;
    if i == 1           % add ply between at middle position
        layupshorttry = [layupshort 90];
    elseif i == length(layupshort)% add ply at most outer position
        layupshorttry = [90 layupshort];
    else % add ply between outer and middle position
        ind = length(layupshort)-i+1;
        layupshorttry = [layupshort(1:ind) 90 layupshort(ind+1:end)];
    end
    % Check the laminate that has been given in for design rules
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midplytry;
        return
    end
    i = i+1;
end

%-% STEP II %-%
% Add a ninety ply from inside to outside and a zero degree midply
i = 1;
while Bcheck == 0 && i <= length(layupshort)
    midplytry = 0;
    if i == 1           % add ply between at middle position
        layupshorttry = [layupshort 90];
    elseif i == length(layupshort)% add ply at most outer position
        layupshorttry = [90 layupshort];
    else % add ply between outer and middle position
        ind = length(layupshort)-i+1;
        layupshorttry = [layupshort(1:ind) 90 layupshort(ind+1:end)];
    end
    % Check the laminate that has been given in for design rules
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midplytry;
        return
    end
    i = i+1;
end

%-% STEP III %-%
% Add a zero ply from inside to outside and a ninety degree midply
i = 1;
while Bcheck == 0 && i <= length(layupshort)
    midplytry = 90;
    if i == 1           % add ply between at middle position
        layupshorttry = [layupshort 0];
    elseif i == length(layupshort)% add ply at most outer position
        layupshorttry = [0 layupshort];
    else % add ply between outer and middle position
        ind = length(layupshort)-i+1;
        layupshorttry = [layupshort(1:ind) 0 layupshort(ind+1:end)];
    end
    % Check the laminate that has been given in for design rules
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midplytry;
        return
    end
    i = i+1;
end

%-% STEP IV %-%
% Add a zero ply from inside to outside and a zero degree midply
i = 1;
while Bcheck == 0 && i <= length(layupshort)
    midplytry = 0;
    if i == 1           % add ply between at middle position
        layupshorttry = [layupshort 0];
    elseif i == length(layupshort)% add ply at most outer position
        layupshorttry = [0 layupshort];
    else % add ply between outer and middle position
        ind = length(layupshort)-i+1;
        layupshorttry = [layupshort(1:ind) 0 layupshort(ind+1:end)];
    end
    % Check the laminate that has been given in for design rules
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midplytry;
        return
    end
    i = i+1;
end

% If no ply could be added then simply return empty matrices as
% solutions
newlayup = [];
newlayupshort = [];
newmidply = [];

return