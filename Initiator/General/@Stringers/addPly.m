%% Function to extend a laminate according to the design rules
% In this function an initial laminate is changed by adding/replacing a ply
% to further improve it. This is done so that the improved laminate can be
% used for optimization.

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
% Bfast: boolean on fastening considerations

% output
% newlayupshort: short notation of laminate suitable for Stringers.getLayup function
% newmidply: angle of the midply (either 0, 90 or NaN) which is suitable
%            for the Stringers.getLayup function
% newlayup: the complete new lay-up that has been found

function [newlayupshort newmidply newlayup] = addPly(layupshort,midply, ...
                           tply,loadcase,stringertype,member,perc10Rule,...
                                      maxtplystacks,Bcrip,B45outside,Bfast)

% Get a vector with the full lay-up of the laminate
layup = Stringers.getLayup(layupshort,midply,'b','s');

%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%
% Check initial laminate
%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%

% Check the laminate that has been given in for design rules
Bcheck = Stringers.checkLaminate(layupshort,midply,tply,loadcase,stringertype,...
                   member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);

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

%-% STEP 1 %-%
% Add a zero ply in the middle or replace ninety degree midply by a zero
% degree midply
if isnan(midply) % no midply in laminate
    layupshorttry = layupshort;    
    midplytry = 0; % add a zero degree midply
else % laminate has a midply
    if midply == 0
        % double the midply
        layupshorttry = [layupshort 0];
        midplytry = NaN;
    else
        layupshorttry = layupshort;
        midplytry = 0; % make the midply zero
    end
end

% Check the laminate that has been given in for design rules
Bcheck = Stringers.checkLaminate(layupshorttry,midplytry,tply,loadcase,...
      stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
                             
% If the laminate meets all requirements then end the function
if Bcheck == 1
    newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
    newlayupshort = layupshorttry;
    newmidply = midplytry;
    return
end

%-% STEP 2 %-%
% Try to add a zero ply at any other location of the laminate
Bcheck = 0;
i = 1;

% While-loop to try every location from outside to the middle
while Bcheck == 0 && i <= length(layupshort)
    if i==1                     % add ply at most outer position
        layupshorttry = [0 layupshort];
    elseif i==length(layupshort)% add ply at middle position
        layupshorttry = [layupshort 0];
    else                        % add ply between outer and middle position
        layupshorttry = [layupshort(1:i-1) 0 layupshort(i:end)];
    end;
    % Check the laminate that has been given in for design rules
    Bcheck = Stringers.checkLaminate(layupshorttry,midply,tply,loadcase,...
      stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
    i = i+1;
end

%-% STEP 3 %-%
% Try to replace double 90 by 45 pair
% determine ply stacks of 90's
q90 = diff([1 layupshort 1] == 90);
noNintsPlyStackShort = find(q90 == -1) - find(q90 == 1);

if max(noNintsPlyStackShort) >= 2
    [~,ind] = max(noNintsPlyStackShort);
    locs = find(q90 == 1);
    loc = locs(ind);
    if loc == 1
        layupshorttry = [45 layupshort(3:end)];
    elseif loc > 1 && loc < length(layupshort)-1
        layupshorttry = [layupshort(1:loc-1) 45 layupshort(loc+2:end)];
    elseif loc == length(layupshort)-1
        layupshorttry = [layupshort(1:end-2) 45];
    end   
    Bcheck = Stringers.checkLaminate(layupshorttry,midply,tply,loadcase,...
      stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % if the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');             
            newlayupshort = layupshorttry;
            newmidply = midply;
            return
        end
end

%-% STEP 4 %-%
% Try to replace 90 by 45 pair
locs90 = find(layupshort == 90);
i = 1;

while Bcheck == 0 && i <= length(locs90)
    if locs90(i) == 1
        layupshorttry = [45 layupshort(2:end)];
    elseif locs90(i) > 1 && locs90(i) < length(layupshort)
        layupshorttry = [layupshort(1:locs90(i)-1) 45 ...
                                              layupshort(locs90(i)+1:end)];
    elseif locs90(i) == length(layupshort)
        layupshorttry = [layupshort(1:end-1) 45];
    end
    Bcheck = Stringers.checkLaminate(layupshorttry,midply,tply,loadcase,...
      stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % if the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
i = i+1;
end

%-% STEP 5 %-%
% If the laminate has a midply which is 90 degrees, then replace it by a
% zero ply and add a 90 degree ply to the laminate
i = 1;

if Bcheck == 0 && midply == 90
    midplytry = 0;
        while Bcheck == 0 && i <= length(layupshort)
            if i == 1           % add ply between at middle position
                layupshorttry = [layupshort 90];
            elseif i == length(layupshort)% add ply at most outer position
                layupshorttry = [90 layupshort];
            else% add ply between outer and middle position
                ind = length(layupshort)-i+1;
                layupshorttry = [layupshort(1:ind) 90 layupshort(ind+1:end)];
            end
            % Check the laminate that has been given in for design rules
            Bcheck = Stringers.checkLaminate(layupshorttry,midplytry,tply,loadcase,...
            stringertype,member,perc10Rule,maxtplystacks,Bcrip,...
                                                         B45outside,Bfast);
            % if the laminate meets all requirements then end the function
            if Bcheck == 1
                newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');                
                newlayupshort = layupshorttry;
                newmidply = midplytry;
                return
            end
        i = i+1;
        end
end

%-% STEP 6 %-%
% Try to add a 90 layer as a midply
if isnan(midply)
    midplytry = 90;
    layupshorttry = layupshort;  
    % Check the laminate that has been given in for design rules
    Bcheck = Stringers.checkLaminate(layupshorttry,midplytry,tply,loadcase,...
      stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % if the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');             
            newlayupshort = layupshorttry;
            newmidply = midplytry;            
            return
        end
end

%-% STEP 7 %-%
% Simply add a 45 pair somewhere in the laminate
i = 1;

if Bcheck == 0
    while Bcheck == 0 && i <= length(layupshort)    
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 45];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [45 layupshort];
        else% add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry = [layupshort(1:ind) 45 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Stringers.checkLaminate(layupshorttry,midply,tply,loadcase,...
          stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        i=i+1;
    end
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
end

%-% STEP 8 %-%
% Try to add a ninety ply at any other location of the laminate
Bcheck = 0;
i = 1;

% While-loop to try every location from middle to the outside
while Bcheck == 0 && i <= length(layupshort)
    if i == 1           % add ply between at middle position
        layupshorttry = [layupshort 90];
    elseif i == length(layupshort)% add ply at most outer position
        layupshorttry = [90 layupshort];
    else % add ply between outer and middle position
        ind = length(layupshort)-i+1;
        layupshorttry = [layupshort(1:ind) 90 layupshort(ind+1:end)];
    end
    % Check the laminate that has been given in for design rules
    Bcheck = Stringers.checkLaminate(layupshorttry,midply,tply,loadcase,...
      stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
    i = i+1;
end

%-% STEP 9 %-%
% Add a 45 pair and a zero midply
i = 1;

if isnan(midply)
    midplytry = 0;
    while Bcheck == 0 && i <= length(layupshort)    
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 45];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [45 layupshort];
        else% add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry = [layupshort(1:ind) 45 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Stringers.checkLaminate(layupshorttry,midplytry,tply,loadcase,...
          stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        i = i+1;
    end
    
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midplytry;
        return
    end
end

%-% STEP 10 %-%
% Add a 45 pair and 0 pair somewhere in the laminate
Bcheck = 0;
i = 1;

% While-loop to try every location from outside to the middle
while Bcheck == 0 && i <= length(layupshort)
    if i==1                     % add ply at most outer position
        layupshorttry = [0 layupshort 45];
    elseif i==length(layupshort)% add ply at middle position
        layupshorttry = [layupshort 0 45];
    else                        % add ply between outer and middle position
        layupshorttry = [layupshort(1:i-1) 0 layupshort(i:end) 45];
    end;
    % Check the laminate that has been given in for design rules
    Bcheck = Stringers.checkLaminate(layupshorttry,midply,tply,loadcase,...
      stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
    i = i+1;
end

%-% STEP 11 %-%
% Add a 45 pair and a ninety midply
i = 1;

if isnan(midply)
    midplytry = 90;
    while Bcheck == 0 && i <= length(layupshort)    
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 45];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [45 layupshort];
        else% add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry = [layupshort(1:ind) 45 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Stringers.checkLaminate(layupshorttry,midplytry,tply,loadcase,...
          stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        i = i+1;
    end
    
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midplytry;
        return
    end
end

%-% STEP 12 %-%
% Add a 45 pair and 90 pair somewhere in the laminate
Bcheck = 0;
i = 1;

% While-loop to try every location from outside to the middle
while Bcheck == 0 && i <= length(layupshort)
    if i == 1           % add ply between at middle position
        layupshorttry = [layupshort 90 45];
    elseif i == length(layupshort)% add ply at most outer position
        layupshorttry = [90 layupshort 45];
    else % add ply between outer and middle position
        ind = length(layupshort)-i+1;
        layupshorttry = [layupshort(1:ind) 90 layupshort(ind+1:end) 45];
    end
    % Check the laminate that has been given in for design rules
    Bcheck = Stringers.checkLaminate(layupshorttry,midply,tply,loadcase,...
      stringertype,member,perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
    i = i+1;
end


disp(' ')
disp('Error!')
disp('For some reason a ply could not be added to the laminate.')

newlayup = layup;
newlayupshort = layupshort;
newmidply = midply;

return