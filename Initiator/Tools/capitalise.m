function str = capitalise(str)
%CAPITALISE Capitalises every new word in a string

str = regexprep(str,'(\<\w)','${upper($1)}');

end

