import { ApiProperty } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import {
  IsByteLength,
  IsString,
  Length,
  Matches,
  MinLength,
} from 'class-validator';
import { LoginDto } from './login.dto';

export class RegisterDto extends LoginDto {
  @ApiProperty({ example: 'Sofía Torres', minLength: 2, maxLength: 80 })
  @Transform(({ value }) =>
    typeof value === 'string' ? value.trim().replace(/\s+/gu, ' ') : value,
  )
  @IsString()
  @Length(2, 80)
  @Matches(/^[^\p{Cc}]+$/u)
  name: string;

  @ApiProperty({
    format: 'password',
    minLength: 8,
    description: 'Máximo 72 bytes en UTF-8.',
  })
  @MinLength(8)
  @Matches(/\S/u)
  @IsByteLength(8, 72)
  declare password: string;
}
