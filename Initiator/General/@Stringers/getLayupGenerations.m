%% Function to determine a list of lay-up generations
% In this function a given number of lay-ups is produced. The first lay-up
% is equal to the initial lay-up specified in the input and each lay-up
% after that is a next-generation lay-up, meaning that a ply (or multiple
% plies) has been added with the Stringers.addPly.m function.

% input
% layupshort: short-hand notation for the lay-up
% midply: midply angle of the lay-up (no midply, then use NaN)
% nogen: total number of generations needed
% tply: ply thickness
% loadcase: load case ('tension' or 'compression')
% stringertype: stringer type ('T' or 'C')
% member: member under consideration
% mintlam: minimum thickness for a laminate
% perc10Rule: percentage used for the 'ten percent rule'
% maxtplystacks: maximum thickness for ply stacks
% Bcrip: boolean on crippling considerations
% B45outside: boolean on 45's on the outside rule
% Bfast: boolean on fastening considerations

% output
% mem: structure with layup definition of member
%    .des.layupshort
%    .des.midply
%    .des.t
%    .des.layup

function [mem] = getLayupGenerations(layupshort,midply,nogen,tply,...
                                     loadcase,stringertype,member,...
                                     mintlam,perc10Rule,maxtplystacks,...
                                     Bcrip,B45outside,Bfast)
 
% initialize a counter gen (for generations)
gen = 1;

% Add initial matrix to the lay-up generations
mem.des(gen).layupshort = layupshort;
mem.des(gen).midply = midply;
mem.des(gen).layup = Stringers.getLayup(mem.des(gen).layupshort,...
                                  mem.des(gen).midply,'b','s');
mem.des(gen).t = length(mem.des(gen).layup)*tply; 
mem.nplies(gen) = length(mem.des(gen).layup);

% Give warning if one of the laminates is too thin (C11.3 DR17)
if mem.des(gen).t < mintlam
    disp('   Error! Execution stopped.')
    disp('   (One of) the initial laminate(s) is too thin.')
    disp(['   thickness thinnest laminate = ' ...
           num2str(mem.des(gen).t) ' mm < ' num2str(mintlam*1000) ' mm'])
    disp(' ')
    disp('   Increase thickness of the initial laminate(s)')
    disp('   and rerun the optimization.')
    disp('Optimization routine stopped prematurely')
end

% Give warning if the initial laminate does not meet lay-up requirements
Bcheck_in = Stringers.checkLaminate(layupshort,midply,tply,loadcase,...
                                  stringertype,member,perc10Rule,...
                                  maxtplystacks,Bcrip,B45outside,Bfast);

if Bcheck_in == 0
    disp('   Error! Execution stopped.')
    disp(['   (One of) the initial laminate(s) is does not meet lay-up '...
                                                          'requirements.'])
    disp(['   laminate in member ' ...
           num2str(member) ' does not meet requirements.'])
    disp(' ')
    disp('   Change the initial lay-up of this laminate')
    disp('   and rerun the optimization.')
    disp('Optimization routine stopped prematurely')
end

% Add all generations in a for-loop
for gen = 2:nogen
   [mem.des(gen).layupshort mem.des(gen).midply] = ...
         Stringers.addPly(mem.des(gen-1).layupshort,mem.des(gen-1).midply,tply,...
                loadcase,stringertype,member,perc10Rule,maxtplystacks,...
                Bcrip,B45outside,Bfast);
   mem.des(gen).layup = Stringers.getLayup(mem.des(gen).layupshort,...
                                     mem.des(gen).midply,'b','s');
   mem.des(gen).t = length(mem.des(gen).layup)*tply;   
   mem.nplies(gen) = length(mem.des(gen).layup);
end

end