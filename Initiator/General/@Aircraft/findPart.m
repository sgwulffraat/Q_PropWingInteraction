function Parts = findPart(obj,parttype,makecell)
%FINDPART Finds a part inside the aircraft and returns an array of object handles
% Method of the Part class
% Syntax: handle = obj.findPart('parttype',forcecell)
% Possible types: Fuselage, {Wing, MainWing}, BoxWing, VerticalTail,
% HorizontalTail, Canard, Engine, AllWings, AllParts
% Type is not case-sensitive
% makecell: true results always in a cell array

allParts = fieldnames(obj.Parts);
n = 0;

if ~exist('makecell','var')
    makecell = false;
end

% Loop throught all parts
for i = 1:length(allParts)
    switch lower(parttype)
        case 'mainpart'
            n = n + 1;
            Parts{n} = obj.Parts.(removeSpaces(obj.MainPart));
            break
        case 'fuselage'
            if isa(obj.Parts.(allParts{i}),'Fuselage') || isa(obj.Parts.(allParts{i}),'MultiBubbleFuselage')
                n = n + 1;
                Parts{n} = obj.Parts.(allParts{i});
            end
        case {'wing','mainwing'}
            if isa(obj.Parts.(allParts{i}),'Wing')
                if strcmpi(obj.Parts.(allParts{i}).Type,'MainWing')
                    n = n + 1;
                    Parts{n} = obj.Parts.(allParts{i});
                end
            elseif isa(obj.Parts.(allParts{i}),'BoxWing')
                n = n + 1;
                Parts{n} = obj.Parts.(allParts{i});
            end
        case {'frontwing', 'rearwing'}
            if isa(obj.Parts.(allParts{i}),'BoxWing')
                n = n + 1;
                if strcmpi(parttype, 'frontwing')
                    Parts{n} = obj.Parts.(allParts{i}).FrontWing;
                elseif strcmpi(parttype, 'rearwing')
                    Parts{n} = obj.Parts.(allParts{i}).RearWing;
                end
            end
        case {'verticaltail','verticalstabiliser'}
            if isa(obj.Parts.(allParts{i}),'Wing')
                if strcmpi(obj.Parts.(allParts{i}).Type,'VerticalTail')
                    n = n + 1;
                    Parts{n} = obj.Parts.(allParts{i});
                end
            end
        case {'horizontaltail','horizontalstabiliser'}
            if isa(obj.Parts.(allParts{i}),'Wing')
                if strcmpi(obj.Parts.(allParts{i}).Type,'HorizontalTail')
                    n = n + 1;
                    Parts{n} = obj.Parts.(allParts{i});
                end
            end
        case 'canard'
            if isa(obj.Parts.(allParts{i}),'Wing')
                if strcmpi(obj.Parts.(allParts{i}).Type,'Canard')
                    n = n + 1;
                    Parts{n} = obj.Parts.(allParts{i});
                end
            end
        case 'boxwing'
            if isa(obj.Parts.(allParts{i}),'BoxWing')
                n = n + 1;
                Parts{n} = obj.Parts.(allParts{i});
            end
        case 'engine'
            if isa(obj.Parts.(allParts{i}),'Engine')
                n = n + 1;
                Parts{n} = obj.Parts.(allParts{i});
            end
        case 'landinggear'
            if isa(obj.Parts.(allParts{i}),'LandingGear')
                n = n + 1;
                Parts{n} = obj.Parts.(allParts{i});
            end
        case 'allwings'
            if isa(obj.Parts.(allParts{i}),'Wing') || ...
                    isa(obj.Parts.(allParts{i}),'BoxWing')
                n = n + 1;
                Parts{n} = obj.Parts.(allParts{i}); % Returns cell since MATLAB can't create array with objects of different class
            end
        case 'allparts'
            if isa(obj.Parts.(allParts{i}),'Part')
                n = n + 1;
                Parts{n} = obj.Parts.(allParts{i});
            end
        case 'dorsalfin'
            if isa(obj.Parts.(allParts{i}),'DorsalFin')
                n = n + 1;
                Parts{n} = obj.Parts.(allParts{i});
            end			
        otherwise
            error('Invalid Parttype!');
    end
end

if ~exist('Parts','var')
    Parts = {};
elseif length(Parts) == 1 && ~makecell
    Parts = Parts{1};
end

end

