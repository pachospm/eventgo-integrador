import {
  Body,
  Controller,
  Get,
  Header,
  HttpCode,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiConflictResponse,
  ApiOperation,
  ApiUnauthorizedResponse,
} from '@nestjs/swagger';
import { ThrottlerGuard } from '@nestjs/throttler';
import { AuthService } from './auth.service';
import { JwtGuard, type AuthRequest } from './jwt.guard';
import { LoginDto } from './login.dto';
import { RegisterDto } from './register.dto';

@Controller('auth')
@ApiUnauthorizedResponse({ description: 'Credenciales o sesión inválidas' })
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Post('register')
  @Header('Cache-Control', 'no-store')
  @UseGuards(ThrottlerGuard)
  @ApiOperation({ summary: 'Crear una cuenta e iniciar sesión' })
  @ApiConflictResponse({ description: 'Correo ya registrado' })
  register(@Body() dto: RegisterDto) {
    return this.auth.register(dto);
  }

  @Post('login')
  @HttpCode(200)
  @Header('Cache-Control', 'no-store')
  @UseGuards(ThrottlerGuard)
  @ApiOperation({ summary: 'Iniciar sesión y emitir un JWT' })
  login(@Body() dto: LoginDto) {
    return this.auth.login(dto);
  }

  @Get('me')
  @Header('Cache-Control', 'no-store')
  @ApiBearerAuth()
  @UseGuards(JwtGuard)
  @ApiOperation({ summary: 'Validar la sesión y obtener el usuario' })
  me(@Req() request: AuthRequest) {
    return request.user;
  }
}
