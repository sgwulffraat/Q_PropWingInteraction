function s = removeSpaces(s)
%REMOVESPACES Removes spaces and other non-text characters from string
s = regexprep(s,'[^\w'']','');
end

