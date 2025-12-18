function outStr = validFieldname(str)

if all(isstrprop(str, 'digit'))
    error('Number cannot be used as a fieldname.');
end

outStr = strjoin(regexp(str, '\w', 'match'),'');
while isstrprop(outStr(1),  'digit')
    outStr = outStr(2:end);
end